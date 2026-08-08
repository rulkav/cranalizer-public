import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/candle_point.dart';
import '../models/chart_period.dart';
import '../models/exchange_connection_status.dart';
import '../models/exchange_id.dart';
import '../models/exchange_market_ticker.dart';
import 'exchange_market_data_source.dart';

class BybitMarketDataSource implements ExchangeMarketDataSource {
  BybitMarketDataSource({required Dio dio}) : _dio = dio;

  static const _restBaseUrl = 'https://api.bybit.com';
  static const _streamUrl = 'wss://stream.bybit.com/v5/public/spot';
  static const _maxTopicsPerSubscribeRequest = 10;
  static const _heartbeatInterval = Duration(seconds: 20);

  final Dio _dio;
  final StreamController<ExchangeConnectionStatus> _statusController =
      StreamController<ExchangeConnectionStatus>.broadcast();
  final StreamController<ExchangeMarketTicker> _tickerController =
      StreamController<ExchangeMarketTicker>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _channelSubscription;
  Timer? _reconnectTimer;
  Timer? _heartbeatTimer;
  List<String> _activeSymbols = <String>[];

  @override
  Stream<ExchangeConnectionStatus> get statusStream => _statusController.stream;

  @override
  Future<List<ExchangeMarketTicker>> fetchTickers() async {
    final validSymbols = <String, Map<String, dynamic>>{};
    String? nextPageCursor;

    do {
      final instrumentsResponse = await _dio.get<dynamic>(
        '$_restBaseUrl/v5/market/instruments-info',
        queryParameters: <String, dynamic>{
          'category': 'spot',
          if (nextPageCursor != null) 'cursor': nextPageCursor,
        },
      );

      final result = instrumentsResponse.data['result'] as Map<String, dynamic>;
      nextPageCursor = (result['nextPageCursor'] as String?)?.trim();
      if (nextPageCursor != null && nextPageCursor.isEmpty) {
        nextPageCursor = null;
      }

      for (final dynamic item in result['list'] as List<dynamic>) {
        final symbol = item as Map<String, dynamic>;
        if (symbol['quoteCoin'] == 'USDT' && symbol['status'] == 'Trading') {
          validSymbols[symbol['symbol'] as String] = symbol;
        }
      }
    } while (nextPageCursor != null);

    final tickerResponse = await _dio.get<dynamic>(
      '$_restBaseUrl/v5/market/tickers',
      queryParameters: const <String, dynamic>{'category': 'spot'},
    );

    final result = <ExchangeMarketTicker>[];
    for (final dynamic item
        in tickerResponse.data['result']['list'] as List<dynamic>) {
      final ticker = item as Map<String, dynamic>;
      final symbol = ticker['symbol'] as String;
      final meta = validSymbols[symbol];
      if (meta == null) {
        continue;
      }

      result.add(
        ExchangeMarketTicker(
          exchange: ExchangeId.bybit,
          symbol: symbol,
          baseAsset: meta['baseCoin'] as String,
          quoteAsset: meta['quoteCoin'] as String,
          price: _toDouble(ticker['lastPrice']),
          quoteVolume24h: _toDouble(ticker['turnover24h']),
          priceChangePercent: _toDouble(ticker['price24hPcnt']) * 100,
          updatedAt: DateTime.now(),
        ),
      );
    }

    return result;
  }

  @override
  Future<List<CandlePoint>> fetchKlines({
    required String symbol,
    required ChartPeriod period,
  }) async {
    final response = await _dio.get<dynamic>(
      '$_restBaseUrl/v5/market/kline',
      queryParameters: <String, dynamic>{
        'category': 'spot',
        'symbol': symbol,
        'interval': period.bybitInterval,
        'limit': period.limit,
      },
    );

    final candles =
        (response.data['result']['list'] as List<dynamic>).map((dynamic item) {
      final candle = item as List<dynamic>;
      return CandlePoint(
        time: DateTime.fromMillisecondsSinceEpoch(
          int.parse(candle[0].toString()),
        ),
        open: _toDouble(candle[1]),
        high: _toDouble(candle[2]),
        low: _toDouble(candle[3]),
        close: _toDouble(candle[4]),
        volume: _toDouble(candle[6]),
      );
    }).toList();

    return candles.reversed.toList();
  }

  @override
  Stream<ExchangeMarketTicker> subscribeTickers(List<String> symbols) {
    final normalizedSymbols = symbols
        .map((symbol) => symbol.toUpperCase())
        .toSet()
      ..removeWhere((symbol) => symbol.isEmpty);
    final nextSymbols = normalizedSymbols.toList()..sort();

    if (_areSymbolsEqual(_activeSymbols, nextSymbols)) {
      return _tickerController.stream;
    }

    _activeSymbols = nextSymbols;
    _restartConnection();
    return _tickerController.stream;
  }

  @override
  Future<void> disconnect() async {
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    await _channelSubscription?.cancel();
    await _channel?.sink.close();
    _channel = null;
    _channelSubscription = null;
    if (!_statusController.isClosed) {
      _statusController.add(ExchangeConnectionStatus.disconnected);
    }
  }

  void _restartConnection() {
    unawaited(disconnect());

    if (_activeSymbols.isEmpty) {
      return;
    }

    _connect(isReconnect: false);
  }

  void _connect({required bool isReconnect}) {
    if (_activeSymbols.isEmpty) {
      return;
    }

    _statusController.add(
      isReconnect
          ? ExchangeConnectionStatus.reconnecting
          : ExchangeConnectionStatus.connecting,
    );

    _channel = WebSocketChannel.connect(Uri.parse(_streamUrl));
    _channelSubscription = _channel!.stream.listen(
      _handleMessage,
      onDone: _scheduleReconnect,
      onError: (_) {
        _statusController.add(ExchangeConnectionStatus.error);
        _scheduleReconnect();
      },
      cancelOnError: true,
    );
    for (final chunk in _buildSubscriptionChunks(_activeSymbols)) {
      _channel!.sink.add(
        jsonEncode(<String, dynamic>{
          'op': 'subscribe',
          'args': chunk,
        }),
      );
    }
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) {
      _channel?.sink.add(jsonEncode(const <String, dynamic>{'op': 'ping'}));
    });
    _statusController.add(ExchangeConnectionStatus.connected);
  }

  void _handleMessage(dynamic rawEvent) {
    final decoded = jsonDecode(rawEvent as String) as Map<String, dynamic>;
    final topic = decoded['topic'] as String?;
    final payload = decoded['data'];
    if (topic == null || payload is! Map<String, dynamic>) {
      return;
    }

    final symbol = topic.split('.').last;
    _tickerController.add(
      ExchangeMarketTicker(
        exchange: ExchangeId.bybit,
        symbol: symbol,
        baseAsset: _extractBaseAsset(symbol),
        quoteAsset: 'USDT',
        price: _toDouble(payload['lastPrice']),
        quoteVolume24h: _toDouble(payload['turnover24h']),
        priceChangePercent: _toDouble(payload['price24hPcnt']) * 100,
        updatedAt: DateTime.now(),
      ),
    );
  }

  void _scheduleReconnect() {
    if (_activeSymbols.isEmpty) {
      return;
    }

    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(
      const Duration(seconds: 2),
      () => _connect(isReconnect: true),
    );
  }

  bool _areSymbolsEqual(List<String> first, List<String> second) {
    if (first.length != second.length) {
      return false;
    }

    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) {
        return false;
      }
    }

    return true;
  }

  double _toDouble(dynamic value) {
    if (value == null) {
      return 0;
    }
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value.toString()) ?? 0;
  }

  String _extractBaseAsset(String symbol) {
    return symbol.endsWith('USDT')
        ? symbol.substring(0, symbol.length - 4)
        : symbol;
  }

  List<List<String>> _buildSubscriptionChunks(List<String> symbols) {
    final topics = symbols.map((symbol) => 'tickers.$symbol').toList();
    final chunks = <List<String>>[];

    for (var index = 0;
        index < topics.length;
        index += _maxTopicsPerSubscribeRequest) {
      final end = (index + _maxTopicsPerSubscribeRequest < topics.length)
          ? index + _maxTopicsPerSubscribeRequest
          : topics.length;
      chunks.add(topics.sublist(index, end));
    }

    return chunks;
  }
}
