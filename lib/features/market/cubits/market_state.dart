part of 'market_cubit.dart';

enum MarketStatus { initial, loading, success, failure }

class MarketState extends Equatable {
  const MarketState({
    this.status = MarketStatus.initial,
    this.pairs = const <TradingPairComparison>[],
    this.errorMessage,
  });

  final MarketStatus status;
  final List<TradingPairComparison> pairs;
  final String? errorMessage;

  MarketState copyWith({
    MarketStatus? status,
    List<TradingPairComparison>? pairs,
    String? errorMessage,
  }) {
    return MarketState(
      status: status ?? this.status,
      pairs: pairs ?? this.pairs,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, pairs, errorMessage];
}
