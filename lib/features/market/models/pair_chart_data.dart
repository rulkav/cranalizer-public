import 'package:equatable/equatable.dart';

import 'candle_point.dart';
import 'chart_period.dart';

class PairChartData extends Equatable {
  const PairChartData({
    required this.symbol,
    required this.period,
    required this.binanceCandles,
    required this.bybitCandles,
  });

  final String symbol;
  final ChartPeriod period;
  final List<CandlePoint> binanceCandles;
  final List<CandlePoint> bybitCandles;

  @override
  List<Object?> get props => [symbol, period, binanceCandles, bybitCandles];
}
