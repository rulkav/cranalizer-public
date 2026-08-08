import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../cubits/exchange_connection_cubit.dart';
import '../cubits/market_cubit.dart';
import '../cubits/market_filter_cubit.dart';
import '../cubits/market_health_cubit.dart';
import '../models/exchange_id.dart';
import '../models/health_check_result.dart';
import '../models/trading_pair_comparison.dart';
import '../widgets/connection_status_chip.dart';
import '../widgets/market_health_panel.dart';
import '../widgets/market_pair_list_item.dart';

class MarketDashboardScreen extends StatelessWidget {
  const MarketDashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crypto Analyzer'),
        actions: [
          BlocBuilder<MarketHealthCubit, MarketHealthState>(
            builder: (context, healthState) {
              return _HealthSummaryBadge(state: healthState);
            },
          ),
          IconButton(
            onPressed: () async {
              await context.read<MarketCubit>().refresh();
              if (context.mounted) {
                await context.read<MarketHealthCubit>().run();
              }
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<MarketCubit, MarketState>(
          builder: (context, marketState) {
            if (marketState.status == MarketStatus.loading &&
                marketState.pairs.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            if (marketState.status == MarketStatus.failure &&
                marketState.pairs.isEmpty) {
              return _ErrorState(
                message:
                    marketState.errorMessage ?? 'Failed to load market data.',
              );
            }

            return BlocBuilder<MarketFilterCubit, MarketFilterState>(
              builder: (context, filterState) {
                final visiblePairs = _filterPairs(
                  marketState.pairs,
                  filterState,
                );
                final maxVolume = _maxVolumeForSelection(
                  visiblePairs,
                  filterState.exchange,
                );

                return CustomScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(16),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          const _Toolbar(),
                          const SizedBox(height: 16),
                          BlocBuilder<ExchangeConnectionCubit,
                              ExchangeConnectionState>(
                            builder: (context, state) {
                              return Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  ConnectionStatusChip(
                                    label: 'Binance',
                                    status: state.binance,
                                  ),
                                  ConnectionStatusChip(
                                    label: 'Bybit',
                                    status: state.bybit,
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          const MarketHealthPanel(),
                          const SizedBox(height: 16),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              visiblePairs.isEmpty
                                  ? 'No pairs match the current filter.'
                                  : 'Tracking ${visiblePairs.length} pairs across Binance and Bybit',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          if (visiblePairs.isNotEmpty)
                            const SizedBox(height: 12),
                        ]),
                      ),
                    ),
                    if (visiblePairs.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Text('Try adjusting search or filters.'),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        sliver: SliverList.separated(
                          itemCount: visiblePairs.length,
                          itemBuilder: (context, index) {
                            final pair = visiblePairs[index];
                            return MarketPairListItem(
                              pair: pair,
                              maxVolume: maxVolume,
                              selectedExchange: filterState.exchange,
                            );
                          },
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  List<TradingPairComparison> _filterPairs(
    List<TradingPairComparison> pairs,
    MarketFilterState filterState,
  ) {
    final normalizedQuery = filterState.query.trim().toLowerCase();

    final filtered = pairs.where((pair) {
      final matchesQuery = normalizedQuery.isEmpty ||
          pair.symbol.toLowerCase().contains(normalizedQuery) ||
          pair.baseAsset.toLowerCase().contains(normalizedQuery) ||
          pair.quoteAsset.toLowerCase().contains(normalizedQuery);

      final matchesFavorites =
          !filterState.showFavoritesOnly || pair.isFavorite;

      final matchesExchange = filterState.exchange == ExchangeId.all ||
          (filterState.exchange == ExchangeId.binance &&
              pair.binance != null) ||
          (filterState.exchange == ExchangeId.bybit && pair.bybit != null);

      return matchesQuery && matchesFavorites && matchesExchange;
    }).toList();

    filtered.sort(
      (first, second) => _volumeForExchange(
        second,
        filterState.exchange,
      ).compareTo(_volumeForExchange(first, filterState.exchange)),
    );
    return filtered;
  }

  double _maxVolumeForSelection(
    List<TradingPairComparison> pairs,
    ExchangeId exchange,
  ) {
    if (pairs.isEmpty) {
      return 0;
    }
    return pairs
        .map((pair) => _maxChartVolumeForExchange(pair, exchange))
        .reduce((current, next) => current > next ? current : next);
  }

  double _volumeForExchange(TradingPairComparison pair, ExchangeId exchange) {
    switch (exchange) {
      case ExchangeId.binance:
        return pair.binanceVolume;
      case ExchangeId.bybit:
        return pair.bybitVolume;
      case ExchangeId.all:
        return pair.averageVolume;
    }
  }

  double _maxChartVolumeForExchange(
    TradingPairComparison pair,
    ExchangeId exchange,
  ) {
    switch (exchange) {
      case ExchangeId.binance:
        return pair.binanceVolume;
      case ExchangeId.bybit:
        return pair.bybitVolume;
      case ExchangeId.all:
        return pair.binanceVolume > pair.bybitVolume
            ? pair.binanceVolume
            : pair.bybitVolume;
    }
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          onChanged: context.read<MarketFilterCubit>().setQuery,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: 'Search pairs like BTCUSDT or SOL',
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 12),
        BlocBuilder<MarketFilterCubit, MarketFilterState>(
          builder: (context, state) {
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final exchange in ExchangeId.values)
                  ChoiceChip(
                    selected: state.exchange == exchange,
                    label: Text(
                      exchange == ExchangeId.all ? 'All' : exchange.label,
                    ),
                    onSelected: (_) {
                      context.read<MarketFilterCubit>().setExchange(exchange);
                    },
                  ),
                FilterChip(
                  selected: state.showFavoritesOnly,
                  label: const Text('Favorites'),
                  onSelected: (_) {
                    context.read<MarketFilterCubit>().toggleFavoritesOnly();
                  },
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: context.read<MarketCubit>().refresh,
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _HealthSummaryBadge extends StatelessWidget {
  const _HealthSummaryBadge({required this.state});

  final MarketHealthState state;

  @override
  Widget build(BuildContext context) {
    final color = _colorForState(context, state.overallState);
    final checkedAt = state.latestCheckedAt;
    final text = checkedAt == null
        ? state.overallState.label
        : '${state.overallState.label} ${DateFormat('HH:mm').format(checkedAt)}';

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: color.withOpacity(0.24)),
          ),
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
      ),
    );
  }

  Color _colorForState(BuildContext context, HealthCheckState state) {
    switch (state) {
      case HealthCheckState.idle:
        return Theme.of(context).colorScheme.outline;
      case HealthCheckState.checking:
        return Colors.orange;
      case HealthCheckState.success:
        return Colors.green;
      case HealthCheckState.blocked:
        return Colors.deepOrange;
      case HealthCheckState.unauthorized:
        return Theme.of(context).colorScheme.error;
      case HealthCheckState.failure:
        return Theme.of(context).colorScheme.error;
    }
  }
}
