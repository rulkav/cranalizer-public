import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/favorite_pairs_storage.dart';

part 'favorites_state.dart';

class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit({required FavoritePairsStorage storage})
      : _storage = storage,
        super(const FavoritesState());

  final FavoritePairsStorage _storage;

  Future<void> initialize() async {
    final symbols = await _storage.read();
    emit(state.copyWith(symbols: symbols, isLoaded: true));
  }

  Future<void> toggle(String symbol) async {
    final nextSymbols = Set<String>.from(state.symbols);
    if (nextSymbols.contains(symbol)) {
      nextSymbols.remove(symbol);
    } else {
      nextSymbols.add(symbol);
    }
    await _storage.write(nextSymbols);
    emit(state.copyWith(symbols: nextSymbols, isLoaded: true));
  }
}
