import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/trading_pair_comparison.dart';
import '../repositories/market_repository.dart';
import '../services/symbol_subscription_selector.dart';
import 'favorites_cubit.dart';

part 'market_state.dart';

class MarketCubit extends Cubit<MarketState> {
  MarketCubit({
    required MarketRepository marketRepository,
    required FavoritesCubit favoritesCubit,
  })  : _marketRepository = marketRepository,
        _favoritesCubit = favoritesCubit,
        super(const MarketState());

  final MarketRepository _marketRepository;
  final FavoritesCubit _favoritesCubit;

  StreamSubscription<FavoritesState>? _favoritesSubscription;
  StreamSubscription<List<TradingPairComparison>>? _marketSubscription;
  Set<String> _favoriteSymbols = const <String>{};
  Set<String> _subscribedSymbols = const <String>{};

  Future<void> initialize() async {
    _favoriteSymbols = _favoritesCubit.state.symbols;
    _favoritesSubscription ??= _favoritesCubit.stream.listen(
      _onFavoritesChanged,
    );
    await load();
  }

  Future<void> load() async {
    emit(state.copyWith(status: MarketStatus.loading, errorMessage: null));

    try {
      final pairs = await _marketRepository.fetchAllPairs(
        favoriteSymbols: _favoriteSymbols,
      );
      emit(
        state.copyWith(
          status: MarketStatus.success,
          pairs: pairs,
          errorMessage: null,
        ),
      );
      await _bindLiveUpdates(pairs);
    } catch (error) {
      emit(
        state.copyWith(
          status: MarketStatus.failure,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  Future<void> refresh() async {
    await load();
  }

  Future<void> _bindLiveUpdates(List<TradingPairComparison> pairs) async {
    _subscribedSymbols =
        selectSubscriptionSymbols(pairs, _favoriteSymbols).toSet();
    await _marketSubscription?.cancel();
    _marketSubscription = _marketRepository
        .watchPairs(currentPairs: pairs, favoriteSymbols: _favoriteSymbols)
        .listen(
      (nextPairs) {
        final pairsWithFavorites = _applyFavorites(nextPairs);
        emit(
          state.copyWith(
            status: MarketStatus.success,
            pairs: pairsWithFavorites,
            errorMessage: null,
          ),
        );
      },
      onError: (Object error) {
        emit(
          state.copyWith(
            status: MarketStatus.failure,
            errorMessage: error.toString(),
          ),
        );
      },
    );
  }

  Future<void> _onFavoritesChanged(FavoritesState favoritesState) async {
    _favoriteSymbols = favoritesState.symbols;

    if (state.status != MarketStatus.success) {
      return;
    }

    final nextPairs = _applyFavorites(state.pairs);
    final nextSubscribedSymbols =
        selectSubscriptionSymbols(nextPairs, _favoriteSymbols).toSet();

    emit(state.copyWith(pairs: nextPairs));

    if (!_areSetsEqual(_subscribedSymbols, nextSubscribedSymbols)) {
      await _bindLiveUpdates(nextPairs);
    }
  }

  List<TradingPairComparison> _applyFavorites(
    List<TradingPairComparison> pairs,
  ) {
    return pairs
        .map(
          (pair) => pair.copyWith(
            isFavorite: _favoriteSymbols.contains(pair.symbol),
          ),
        )
        .toList()
      ..sort(
        (first, second) => second.totalVolume.compareTo(first.totalVolume),
      );
  }

  bool _areSetsEqual(Set<String> first, Set<String> second) {
    if (first.length != second.length) {
      return false;
    }

    for (final value in first) {
      if (!second.contains(value)) {
        return false;
      }
    }

    return true;
  }

  @override
  Future<void> close() async {
    await _favoritesSubscription?.cancel();
    await _marketSubscription?.cancel();
    await _marketRepository.disconnect();
    return super.close();
  }
}
