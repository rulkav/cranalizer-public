import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/exchange_connection_status.dart';
import '../services/exchange_market_data_source.dart';

part 'exchange_connection_state.dart';

class ExchangeConnectionCubit extends Cubit<ExchangeConnectionState> {
  ExchangeConnectionCubit({
    required ExchangeMarketDataSource binanceSource,
    required ExchangeMarketDataSource bybitSource,
  })  : _binanceSource = binanceSource,
        _bybitSource = bybitSource,
        super(const ExchangeConnectionState());

  static const String binanceSourceName = 'binance-market-data-source';
  static const String bybitSourceName = 'bybit-market-data-source';

  final ExchangeMarketDataSource _binanceSource;
  final ExchangeMarketDataSource _bybitSource;

  StreamSubscription<ExchangeConnectionStatus>? _binanceSubscription;
  StreamSubscription<ExchangeConnectionStatus>? _bybitSubscription;

  void bind() {
    _binanceSubscription ??= _binanceSource.statusStream.listen(
      (status) => emit(state.copyWith(binance: status)),
    );
    _bybitSubscription ??= _bybitSource.statusStream.listen(
      (status) => emit(state.copyWith(bybit: status)),
    );
  }

  @override
  Future<void> close() async {
    await _binanceSubscription?.cancel();
    await _bybitSubscription?.cancel();
    return super.close();
  }
}
