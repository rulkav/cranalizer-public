import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class MarketHealthCheckService {
  MarketHealthCheckService({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<String> checkBinanceRest() async {
    final response = await _dio.get<dynamic>(
      'https://api.binance.com/api/v3/ticker/24hr',
      queryParameters: const {'symbol': 'BTCUSDT'},
    );
    final payload = response.data as Map<String, dynamic>;
    return 'REST OK: ${payload['symbol']} ${payload['lastPrice']}';
  }

  Future<String> checkBybitRest() async {
    final response = await _dio.get<dynamic>(
      'https://api.bybit.com/v5/market/tickers',
      queryParameters: const {
        'category': 'spot',
        'symbol': 'BTCUSDT',
      },
    );
    final payload = (response.data['result']['list'] as List<dynamic>).first
        as Map<String, dynamic>;
    return 'REST OK: ${payload['symbol']} ${payload['lastPrice']}';
  }

  Future<String> checkBinanceWebSocket() async {
    final channel = WebSocketChannel.connect(
      Uri.parse('wss://stream.binance.com:9443/ws/btcusdt@ticker'),
    );

    try {
      final raw =
          await channel.stream.first.timeout(const Duration(seconds: 10));
      final payload = jsonDecode(raw as String) as Map<String, dynamic>;
      return 'WS OK: ${payload['s']} ${payload['c']}';
    } finally {
      await channel.sink.close();
    }
  }

  Future<String> checkBybitWebSocket() async {
    final channel = WebSocketChannel.connect(
      Uri.parse('wss://stream.bybit.com/v5/public/spot'),
    );

    try {
      channel.sink.add(
        jsonEncode({
          'op': 'subscribe',
          'args': ['tickers.BTCUSDT'],
        }),
      );

      final completer = Completer<String>();
      late final StreamSubscription<dynamic> subscription;
      subscription = channel.stream.listen((dynamic raw) {
        final payload = jsonDecode(raw as String) as Map<String, dynamic>;
        if (payload['topic'] == 'tickers.BTCUSDT' &&
            payload['data'] is Map<String, dynamic>) {
          final data = payload['data'] as Map<String, dynamic>;
          if (!completer.isCompleted) {
            completer.complete('WS OK: BTCUSDT ${data['lastPrice']}');
          }
        }
      });

      final message =
          await completer.future.timeout(const Duration(seconds: 10));
      await subscription.cancel();
      return message;
    } finally {
      await channel.sink.close();
    }
  }
}
