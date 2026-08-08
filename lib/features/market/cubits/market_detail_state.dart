part of 'market_detail_cubit.dart';

enum MarketDetailStatus {
  initial,
  loading,
  success,
  failure,
}

class MarketDetailState extends Equatable {
  const MarketDetailState({
    required this.symbol,
    required this.period,
    required this.status,
    this.chartData,
    this.errorMessage,
  });

  factory MarketDetailState.initial({required String symbol}) {
    return MarketDetailState(
      symbol: symbol,
      period: ChartPeriod.day1,
      status: MarketDetailStatus.initial,
    );
  }

  final String symbol;
  final ChartPeriod period;
  final MarketDetailStatus status;
  final PairChartData? chartData;
  final String? errorMessage;

  MarketDetailState copyWith({
    ChartPeriod? period,
    MarketDetailStatus? status,
    PairChartData? chartData,
    String? errorMessage,
  }) {
    return MarketDetailState(
      symbol: symbol,
      period: period ?? this.period,
      status: status ?? this.status,
      chartData: chartData ?? this.chartData,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [symbol, period, status, chartData, errorMessage];
}
