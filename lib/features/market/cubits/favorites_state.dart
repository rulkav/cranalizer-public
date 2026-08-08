part of 'favorites_cubit.dart';

class FavoritesState extends Equatable {
  const FavoritesState({
    this.symbols = const <String>{},
    this.isLoaded = false,
  });

  final Set<String> symbols;
  final bool isLoaded;

  FavoritesState copyWith({Set<String>? symbols, bool? isLoaded}) {
    return FavoritesState(
      symbols: symbols ?? this.symbols,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }

  @override
  List<Object?> get props => [symbols, isLoaded];
}
