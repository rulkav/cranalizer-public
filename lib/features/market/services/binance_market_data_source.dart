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

class BinanceMarketDataSource implements ExchangeMarketDataSource {
  BinanceMarketDataSource({required Dio dio}) : _dio = dio;

  static const _restBaseUrl = 'https://api.binance.com';
  static const _streamBaseUrl = 'wss://stream.binance.com:9443/stream?streams=';

  final Dio _dio;
  final StreamController<ExchangeConnectionStatus> _statusController =
      StreamController<ExchangeConnectionStatus>.broadcast();
  final StreamController<ExchangeMarketTicker> _tickerController =
      StreamController<ExchangeMarketTicker>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _channelSubscription;
  Timer? _reconnectTimer;
  List<String> _activeSymbols = <String>[];

  @override
  Stream<ExchangeConnectionStatus> get statusStream => _statusController.stream;

  @override
  Future<List<ExchangeMarketTicker>> fetchTickers() async {
    final exchangeInfoResponse = await _dio.get<dynamic>(
      '$_restBaseUrl/api/v3/exchangeInfo',
    );
    final tickerResponse = await _dio.get<dynamic>(
      '$_restBaseUrl/api/v3/ticker/24hr',
    );

    final validSymbols = <String, Map<String, dynamic>>{};
    for (final dynamic item
        in exchangeInfoResponse.data['symbols'] as List<dynamic>) {
      final symbol = item as Map<String, dynamic>;
      if (symbol['quoteAsset'] == 'USDT' && symbol['status'] == 'TRADING') {
        validSymbols[symbol['symbol'] as String] = symbol;
      }
    }

    final result = <ExchangeMarketTicker>[];
    for (final dynamic item in tickerResponse.data as List<dynamic>) {
      final ticker = item as Map<String, dynamic>;
      final symbol = ticker['symbol'] as String;
      final meta = validSymbols[symbol];
      if (meta == null) {
        continue;
      }

      result.add(
        ExchangeMarketTicker(
          exchange: ExchangeId.binance,
          symbol: symbol,
          baseAsset: meta['baseAsset'] as String,
          quoteAsset: meta['quoteAsset'] as String,
          price: _toDouble(ticker['lastPrice']),
          quoteVolume24h: _toDouble(ticker['quoteVolume']),
          priceChangePercent: _toDouble(ticker['priceChangePercent']),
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
      '$_restBaseUrl/api/v3/klines',
      queryParameters: <String, dynamic>{
        'symbol': symbol,
        'interval': period.binanceInterval,
        'limit': period.limit,
      },
    );

    return (response.data as List<dynamic>).map((dynamic item) {
      final candle = item as List<dynamic>;
      return CandlePoint(
        time: DateTime.fromMillisecondsSinceEpoch(candle[0] as int),
        open: _toDouble(candle[1]),
        high: _toDouble(candle[2]),
        low: _toDouble(candle[3]),
        close: _toDouble(candle[4]),
        volume: _toDouble(candle[7]),
      );
    }).toList();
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

    final streamPath = _activeSymbols
        .map((symbol) => '${symbol.toLowerCase()}@ticker')
        .join('/');

    _channel = WebSocketChannel.connect(
      Uri.parse('$_streamBaseUrl$streamPath'),
    );
    _channelSubscription = _channel!.stream.listen(
      _handleMessage,
      onDone: _scheduleReconnect,
      onError: (_) {
        _statusController.add(ExchangeConnectionStatus.error);
        _scheduleReconnect();
      },
      cancelOnError: true,
    );
    _statusController.add(ExchangeConnectionStatus.connected);
  }

  void _handleMessage(dynamic rawEvent) {
    final decoded = jsonDecode(rawEvent as String) as Map<String, dynamic>;
    final payload = decoded['data'] as Map<String, dynamic>;
    final symbol = payload['s'] as String;

    _tickerController.add(
      ExchangeMarketTicker(
        exchange: ExchangeId.binance,
        symbol: symbol,
        baseAsset: _extractBaseAsset(symbol),
        quoteAsset: 'USDT',
        price: _toDouble(payload['c']),
        quoteVolume24h: _toDouble(payload['q']),
        priceChangePercent: _toDouble(payload['P']),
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
}
