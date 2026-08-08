import 'package:equatable/equatable.dart';

import 'exchange_id.dart';

class ExchangeMarketTicker extends Equatable {
  const ExchangeMarketTicker({
    required this.exchange,
    required this.symbol,
    required this.baseAsset,
    required this.quoteAsset,
    required this.price,
    required this.quoteVolume24h,
    required this.priceChangePercent,
    required this.updatedAt,
  });

  final ExchangeId exchange;
  final String symbol;
  final String baseAsset;
  final String quoteAsset;
  final double price;
  final double quoteVolume24h;
  final double priceChangePercent;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
        exchange,
        symbol,
        baseAsset,
        quoteAsset,
        price,
        quoteVolume24h,
        priceChangePercent,
        updatedAt,
      ];
}
