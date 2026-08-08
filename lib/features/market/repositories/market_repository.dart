import 'dart:async';

import '../models/chart_period.dart';
import '../models/exchange_market_ticker.dart';
import '../models/pair_chart_data.dart';
import '../models/trading_pair_comparison.dart';
import '../services/exchange_market_data_source.dart';
import '../services/symbol_subscription_selector.dart';

abstract class MarketRepository {
  Future<List<TradingPairComparison>> fetchAllPairs({
    required Set<String> favoriteSymbols,
  });

  Stream<List<TradingPairComparison>> watchPairs({
    required List<TradingPairComparison> currentPairs,
    required Set<String> favoriteSymbols,
  });

  Future<PairChartData> fetchPairChart({
    required String symbol,
    required ChartPeriod period,
  });

  Future<void> disconnect();
}

class MarketRepositoryImpl implements MarketRepository {
  MarketRepositoryImpl({
    required ExchangeMarketDataSource binanceDataSource,
    required ExchangeMarketDataSource bybitDataSource,
  })  : _binanceDataSource = binanceDataSource,
        _bybitDataSource = bybitDataSource;

  final ExchangeMarketDataSource _binanceDataSource;
  final ExchangeMarketDataSource _bybitDataSource;

  @override
  Future<List<TradingPairComparison>> fetchAllPairs({
    required Set<String> favoriteSymbols,
  }) async {
    final responses = await Future.wait<List<ExchangeMarketTicker>>([
      _binanceDataSource.fetchTickers(),
      _bybitDataSource.fetchTickers(),
    ]);

    final binanceMap = {
      for (final ticker in responses[0]) ticker.symbol: ticker,
    };
    final bybitMap = {for (final ticker in responses[1]) ticker.symbol: ticker};

    final commonSymbols = binanceMap.keys.toSet().intersection(
          bybitMap.keys.toSet(),
        )..removeWhere((symbol) => symbol.trim().isEmpty);

    final pairs = commonSymbols.map((symbol) {
      final binance = binanceMap[symbol]!;
      final bybit = bybitMap[symbol]!;
      return TradingPairComparison(
        symbol: symbol,
        baseAsset: binance.baseAsset,
        quoteAsset: binance.quoteAsset,
        binance: binance,
        bybit: bybit,
        isFavorite: favoriteSymbols.contains(symbol),
      );
    }).toList();

    pairs.sort(
      (first, second) => second.totalVolume.compareTo(first.totalVolume),
    );
    return pairs;
  }

  @override
  Stream<List<TradingPairComparison>> watchPairs({
    required List<TradingPairComparison> currentPairs,
    required Set<String> favoriteSymbols,
  }) {
    final controller = StreamController<List<TradingPairComparison>>();
    final markets = {
      for (final pair in currentPairs)
        pair.symbol: pair.copyWith(
          isFavorite: favoriteSymbols.contains(pair.symbol),
        ),
    };

    final symbols = selectSubscriptionSymbols(
      currentPairs,
      favoriteSymbols,
    );

    late final StreamSubscription<dynamic> binanceSubscription;
    late final StreamSubscription<dynamic> bybitSubscription;

    void emitMarkets() {
      final nextPairs = markets.values.toList()
        ..sort(
          (first, second) => second.totalVolume.compareTo(first.totalVolume),
        );
      if (!controller.isClosed) {
        controller.add(nextPairs);
      }
    }

    void applyTicker(ExchangeMarketTicker ticker) {
      final current = markets[ticker.symbol];
      if (current == null) {
        return;
      }

      markets[ticker.symbol] = current.copyWith(
        binance: ticker.exchange == current.binance?.exchange
            ? ticker
            : current.binance,
        bybit:
            ticker.exchange == current.bybit?.exchange ? ticker : current.bybit,
        isFavorite: favoriteSymbols.contains(ticker.symbol),
      );

      emitMarkets();
    }

    binanceSubscription =
        _binanceDataSource.subscribeTickers(symbols).listen(applyTicker);
    bybitSubscription =
        _bybitDataSource.subscribeTickers(symbols).listen(applyTicker);

    controller.onCancel = () async {
      await binanceSubscription.cancel();
      await bybitSubscription.cancel();
      await disconnect();
    };

    return controller.stream;
  }

  @override
  Future<PairChartData> fetchPairChart({
    required String symbol,
    required ChartPeriod period,
  }) async {
    final responses = await Future.wait([
      _binanceDataSource.fetchKlines(symbol: symbol, period: period),
      _bybitDataSource.fetchKlines(symbol: symbol, period: period),
    ]);

    return PairChartData(
      symbol: symbol,
      period: period,
      binanceCandles: responses[0],
      bybitCandles: responses[1],
    );
  }

  @override
  Future<void> disconnect() async {
    await Future.wait<void>([
      _binanceDataSource.disconnect(),
      _bybitDataSource.disconnect(),
    ]);
  }
}
