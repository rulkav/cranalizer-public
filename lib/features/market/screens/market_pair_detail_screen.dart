import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../cubits/favorites_cubit.dart';
import '../cubits/market_detail_cubit.dart';
import '../models/chart_period.dart';
import '../models/trading_pair_comparison.dart';
import '../repositories/market_repository.dart';
import '../widgets/metric_badge.dart';
import '../widgets/price_history_chart.dart';

class MarketPairDetailScreen extends StatelessWidget {
  const MarketPairDetailScreen({
    Key? key,
    required this.pair,
  }) : super(key: key);

  final TradingPairComparison pair;

  static Route<void> route({
    required TradingPairComparison pair,
    required MarketRepository marketRepository,
  }) {
    return MaterialPageRoute<void>(
      builder: (context) => BlocProvider(
        create: (_) => MarketDetailCubit(
          marketRepository: marketRepository,
          symbol: pair.symbol,
        )..load(),
        child: MarketPairDetailScreen(pair: pair),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final numberFormatter = NumberFormat.compactCurrency(
      symbol: '\$',
      decimalDigits: 2,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('${pair.baseAsset}/${pair.quoteAsset}'),
        actions: [
          BlocBuilder<FavoritesCubit, FavoritesState>(
            builder: (context, state) {
              final isFavorite = state.symbols.contains(pair.symbol);
              return IconButton(
                onPressed: () {
                  context.read<FavoritesCubit>().toggle(pair.symbol);
                },
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? Colors.red : null,
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<MarketDetailCubit, MarketDetailState>(
          builder: (context, state) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    MetricBadge(
                      label: 'Average volume',
                      value: numberFormatter.format(pair.averageVolume),
                    ),
                    MetricBadge(
                      label: 'Total volume',
                      value: numberFormatter.format(pair.totalVolume),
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
                const SizedBox(height: 20),
                _PeriodSelector(
                  selectedPeriod: state.period,
                  onPeriodSelected: (period) {
                    context.read<MarketDetailCubit>().load(period);
                  },
                ),
                const SizedBox(height: 16),
                Container(
                  height: 280,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceVariant
                        .withOpacity(0.35),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: state.status == MarketDetailStatus.loading &&
                          state.chartData == null
                      ? const Center(child: CircularProgressIndicator())
                      : state.status == MarketDetailStatus.failure
                          ? Center(
                              child: Text(
                                state.errorMessage ??
                                    'Failed to load chart data.',
                                textAlign: TextAlign.center,
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${state.period.label} price history',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: PriceHistoryChart(
                                    binanceCandles:
                                        state.chartData?.binanceCandles ??
                                            const [],
                                    bybitCandles:
                                        state.chartData?.bybitCandles ??
                                            const [],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const _Legend(),
                              ],
                            ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _DetailExchangeCard(
                        label: 'Binance',
                        price: pair.binance?.price,
                        volume: pair.binanceVolume,
                        change: pair.binance?.priceChangePercent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DetailExchangeCard(
                        label: 'Bybit',
                        price: pair.bybit?.price,
                        volume: pair.bybitVolume,
                        change: pair.bybit?.priceChangePercent,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({
    required this.selectedPeriod,
    required this.onPeriodSelected,
  });

  final ChartPeriod selectedPeriod;
  final ValueChanged<ChartPeriod> onPeriodSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final period in ChartPeriod.values)
          ChoiceChip(
            selected: selectedPeriod == period,
            label: Text(period.label),
            onSelected: (_) => onPeriodSelected(period),
          ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        _LegendDot(color: Colors.orange, label: 'Binance'),
        SizedBox(width: 16),
        _LegendDot(color: Colors.cyan, label: 'Bybit'),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }
}

class _DetailExchangeCard extends StatelessWidget {
  const _DetailExchangeCard({
    required this.label,
    required this.price,
    required this.volume,
    required this.change,
  });

  final String label;
  final double? price;
  final double volume;
  final double? change;

  @override
  Widget build(BuildContext context) {
    final priceFormatter =
        NumberFormat.currency(symbol: '\$', decimalDigits: 4);
    final volumeFormatter = NumberFormat.compactCurrency(
      symbol: '\$',
      decimalDigits: 2,
    );
    final changeValue = change ?? 0;
    final changeColor = changeValue >= 0 ? Colors.green : Colors.redAccent;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Text(priceFormatter.format(price ?? 0)),
          const SizedBox(height: 4),
          Text(
            '${changeValue.toStringAsFixed(2)}%',
            style: TextStyle(color: changeColor),
          ),
          const SizedBox(height: 10),
          Text(
            '24h volume ${volumeFormatter.format(volume)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
