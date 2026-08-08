import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/chart_period.dart';
import '../models/pair_chart_data.dart';
import '../repositories/market_repository.dart';

part 'market_detail_state.dart';

class MarketDetailCubit extends Cubit<MarketDetailState> {
  MarketDetailCubit({
    required MarketRepository marketRepository,
    required String symbol,
  })  : _marketRepository = marketRepository,
        _symbol = symbol,
        super(MarketDetailState.initial(symbol: symbol));

  final MarketRepository _marketRepository;
  final String _symbol;

  Future<void> load([ChartPeriod? nextPeriod]) async {
    final period = nextPeriod ?? state.period;
    emit(state.copyWith(status: MarketDetailStatus.loading, period: period));

    try {
      final chartData = await _marketRepository.fetchPairChart(
        symbol: _symbol,
        period: period,
      );
      emit(
        state.copyWith(
          status: MarketDetailStatus.success,
          period: period,
          chartData: chartData,
          errorMessage: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: MarketDetailStatus.failure,
          period: period,
          errorMessage: error.toString(),
        ),
      );
    }
  }
}
