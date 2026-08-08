import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/exchange_id.dart';

part 'market_filter_state.dart';

class MarketFilterCubit extends Cubit<MarketFilterState> {
  MarketFilterCubit() : super(const MarketFilterState());

  void setQuery(String query) {
    emit(state.copyWith(query: query));
  }

  void setExchange(ExchangeId exchange) {
    emit(state.copyWith(exchange: exchange));
  }

  void toggleFavoritesOnly() {
    emit(state.copyWith(showFavoritesOnly: !state.showFavoritesOnly));
  }
}
