part of 'market_filter_cubit.dart';

class MarketFilterState extends Equatable {
  const MarketFilterState({
    this.query = '',
    this.exchange = ExchangeId.all,
    this.showFavoritesOnly = false,
  });

  final String query;
  final ExchangeId exchange;
  final bool showFavoritesOnly;

  MarketFilterState copyWith({
    String? query,
    ExchangeId? exchange,
    bool? showFavoritesOnly,
  }) {
    return MarketFilterState(
      query: query ?? this.query,
      exchange: exchange ?? this.exchange,
      showFavoritesOnly: showFavoritesOnly ?? this.showFavoritesOnly,
    );
  }

  @override
  List<Object?> get props => [query, exchange, showFavoritesOnly];
}
