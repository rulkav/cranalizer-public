import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../cubits/favorites_cubit.dart';
import '../models/exchange_id.dart';
import '../models/trading_pair_comparison.dart';
import '../repositories/market_repository.dart';
import '../screens/market_pair_detail_screen.dart';
import 'metric_badge.dart';
import 'volume_bar.dart';

class MarketPairListItem extends StatelessWidget {
  const MarketPairListItem({
    Key? key,
    required this.pair,
    required this.maxVolume,
    required this.selectedExchange,
  }) : super(key: key);

  final TradingPairComparison pair;
  final double maxVolume;
  final ExchangeId selectedExchange;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final compactFormatter = NumberFormat.compactCurrency(
      symbol: '\$',
      decimalDigits: 2,
    );

    return Card(
      elevation: 0,
      color: colorScheme.surfaceVariant.withOpacity(0.35),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () {
          Navigator.of(context).push(
            MarketPairDetailScreen.route(
              pair: pair,
              marketRepository: context.read<MarketRepository>(),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${pair.baseAsset}/${pair.quoteAsset}',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Symbol: ${pair.symbol}',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () =>
                        context.read<FavoritesCubit>().toggle(pair.symbol),
                    icon: Icon(
                      pair.isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: pair.isFavorite ? Colors.red : Colors.grey,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  MetricBadge(
                    label: 'Total volume',
                    value: compactFormatter.format(pair.totalVolume),
                  ),
                  MetricBadge(
                    label: 'Price diff',
                    value: pair.priceDifferencePercent == null
                        ? 'N/A'
                        : '${pair.priceDifferencePercent!.toStringAsFixed(2)}%',
                    accentColor: pair.priceDifferencePercent == null
                        ? Colors.grey
                        : (pair.priceDifferencePercent! >= 0
                            ? Colors.green
                            : Colors.redAccent),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              VolumeBar(
                binanceVolume: pair.binanceVolume,
                bybitVolume: pair.bybitVolume,
                maxVolume: maxVolume,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _ExchangeStat(
                      label: 'Binance',
                      price: pair.binance?.price,
                      priceChangePercent: pair.binance?.priceChangePercent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ExchangeStat(
                      label: 'Bybit',
                      price: pair.bybit?.price,
                      priceChangePercent: pair.bybit?.priceChangePercent,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExchangeStat extends StatelessWidget {
  const _ExchangeStat({
    required this.label,
    required this.price,
    required this.priceChangePercent,
  });

  final String label;
  final double? price;
  final double? priceChangePercent;

  @override
  Widget build(BuildContext context) {
    final change = priceChangePercent ?? 0;
    final changeColor =
        change >= 0 ? Colors.green : Theme.of(context).colorScheme.error;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withOpacity(0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            _formatPrice(price),
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            '24h ${change >= 0 ? '+' : ''}${change.toStringAsFixed(2)}%',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: changeColor),
          ),
        ],
      ),
    );
  }

  String _formatPrice(double? value) {
    if (value == null) {
      return 'N/A';
    }

    final absolute = value.abs();
    final decimalDigits = absolute >= 1000
        ? 2
        : absolute >= 1
            ? 4
            : absolute >= 0.01
                ? 6
                : 8;

    return NumberFormat.currency(
      symbol: '\$',
      decimalDigits: decimalDigits,
    ).format(value);
  }
}
