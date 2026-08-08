import 'package:equatable/equatable.dart';

import 'exchange_market_ticker.dart';

class TradingPairComparison extends Equatable {
  const TradingPairComparison({
    required this.symbol,
    required this.baseAsset,
    required this.quoteAsset,
    this.binance,
    this.bybit,
    this.isFavorite = false,
  });

  final String symbol;
  final String baseAsset;
  final String quoteAsset;
  final ExchangeMarketTicker? binance;
  final ExchangeMarketTicker? bybit;
  final bool isFavorite;

  double get totalVolume =>
      (binance?.quoteVolume24h ?? 0) + (bybit?.quoteVolume24h ?? 0);

  double get averageVolume {
    final volumes = [
      if (binance != null) binance!.quoteVolume24h,
      if (bybit != null) bybit!.quoteVolume24h,
    ];
    if (volumes.isEmpty) {
      return 0;
    }

    return totalVolume / volumes.length;
  }

  double get binanceVolume => binance?.quoteVolume24h ?? 0;
  double get bybitVolume => bybit?.quoteVolume24h ?? 0;

  double? get priceDifferencePercent {
    final binancePrice = binance?.price;
    final bybitPrice = bybit?.price;

    if (binancePrice == null || bybitPrice == null || bybitPrice == 0) {
      return null;
    }

    return ((binancePrice - bybitPrice) / bybitPrice) * 100;
  }

  DateTime? get updatedAt {
    final timestamps = [
      if (binance != null) binance!.updatedAt,
      if (bybit != null) bybit!.updatedAt,
    ];
    if (timestamps.isEmpty) {
      return null;
    }

    timestamps.sort();
    return timestamps.last;
  }

  TradingPairComparison copyWith({
    ExchangeMarketTicker? binance,
    ExchangeMarketTicker? bybit,
    bool? isFavorite,
  }) {
    return TradingPairComparison(
      symbol: symbol,
      baseAsset: baseAsset,
      quoteAsset: quoteAsset,
      binance: binance ?? this.binance,
      bybit: bybit ?? this.bybit,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  @override
  List<Object?> get props => [
        symbol,
        baseAsset,
        quoteAsset,
        binance,
        bybit,
        isFavorite,
      ];
}
