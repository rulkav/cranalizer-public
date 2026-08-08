import 'package:cripto_analizer/features/market/models/exchange_id.dart';
import 'package:cripto_analizer/features/market/models/exchange_market_ticker.dart';
import 'package:cripto_analizer/features/market/models/trading_pair_comparison.dart';
import 'package:cripto_analizer/features/market/services/symbol_subscription_selector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SymbolSubscriptionSelector', () {
    test(
      'keeps top symbols, threshold symbols and favorites without duplicates',
      () {
        final pairs = List<TradingPairComparison>.generate(
          25,
          (index) => TradingPairComparison(
            symbol: 'PAIR$index',
            baseAsset: 'PAIR$index',
            quoteAsset: 'USDT',
            isFavorite: false,
          ),
        ).asMap().entries.map((entry) {
          final volume = (25 - entry.key).toDouble() * 1000;
          return entry.value.copyWith(
            binance: _ticker(
              entry.value.symbol,
              volume,
              ExchangeId.binance,
            ),
            bybit: _ticker(
              entry.value.symbol,
              volume / 2,
              ExchangeId.bybit,
            ),
          );
        }).toList();

        final symbols = selectSubscriptionSymbols(
          pairs,
          const <String>{'PAIR24'},
        );

        expect(symbols.length, greaterThanOrEqualTo(20));
        expect(symbols.contains('PAIR0'), isTrue);
        expect(symbols.contains('PAIR24'), isTrue);
        expect(symbols.toSet().length, symbols.length);
      },
    );
  });
}

ExchangeMarketTicker _ticker(
  String symbol,
  double volume,
  ExchangeId exchange,
) {
  return ExchangeMarketTicker(
    exchange: exchange,
    symbol: symbol,
    baseAsset: symbol,
    quoteAsset: 'USDT',
    price: 1,
    quoteVolume24h: volume,
    priceChangePercent: 0,
    updatedAt: DateTime(2026),
  );
}
