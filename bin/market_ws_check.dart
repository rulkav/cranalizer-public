import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:web_socket_channel/io.dart';

Future<void> main() async {
  await checkBinance();
  await checkBybit();
}

Future<void> checkBinance() async {
  final channel = IOWebSocketChannel.connect(
    Uri.parse('wss://stream.binance.com:9443/ws/btcusdt@ticker'),
  );

  try {
    final raw = await channel.stream.first.timeout(const Duration(seconds: 10));
    final data = jsonDecode(raw as String) as Map<String, dynamic>;
    stdout.writeln(
      jsonEncode({
        'exchange': 'binance',
        'symbol': data['s'],
        'lastPrice': data['c'],
        'quoteVolume': data['q'],
      }),
    );
  } finally {
    await channel.sink.close();
  }
}

Future<void> checkBybit() async {
  final channel = IOWebSocketChannel.connect(
    Uri.parse('wss://stream.bybit.com/v5/public/spot'),
  );

  try {
    channel.sink.add(
      jsonEncode({
        'op': 'subscribe',
        'args': ['tickers.BTCUSDT'],
      }),
    );

    final completer = Completer<void>();
    late final StreamSubscription<dynamic> subscription;

    subscription = channel.stream.listen((dynamic raw) {
      final data = jsonDecode(raw as String) as Map<String, dynamic>;
      if (data['topic'] == 'tickers.BTCUSDT' &&
          data['data'] is Map<String, dynamic>) {
        final payload = data['data'] as Map<String, dynamic>;
        stdout.writeln(
          jsonEncode({
            'exchange': 'bybit',
            'symbol': 'BTCUSDT',
            'lastPrice': payload['lastPrice'],
            'turnover24h': payload['turnover24h'],
          }),
        );
        if (!completer.isCompleted) {
          completer.complete();
        }
      }
    });

    await completer.future.timeout(const Duration(seconds: 10));
    await subscription.cancel();
  } finally {
    await channel.sink.close();
  }
}
