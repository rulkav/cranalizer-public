import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/health_check_result.dart';
import '../services/market_health_check_service.dart';
import '../services/market_health_storage.dart';

part 'market_health_state.dart';

class MarketHealthCubit extends Cubit<MarketHealthState> {
  MarketHealthCubit({
    required MarketHealthCheckService healthCheckService,
    required MarketHealthStorage storage,
  })  : _healthCheckService = healthCheckService,
        _storage = storage,
        super(const MarketHealthState());

  final MarketHealthCheckService _healthCheckService;
  final MarketHealthStorage _storage;

  Future<void> restore() async {
    final snapshot = await _storage.read();
    if (snapshot == null) {
      return;
    }

    emit(
      state.copyWith(
        isStarted: true,
        binanceRest: snapshot.binanceRest,
        binanceWebSocket: snapshot.binanceWebSocket,
        bybitRest: snapshot.bybitRest,
        bybitWebSocket: snapshot.bybitWebSocket,
      ),
    );
  }

  Future<void> run() async {
    emit(
      const MarketHealthState(
        isStarted: true,
        isChecking: true,
        binanceRest: EndpointHealth(state: HealthCheckState.checking),
        binanceWebSocket: EndpointHealth(state: HealthCheckState.checking),
        bybitRest: EndpointHealth(state: HealthCheckState.checking),
        bybitWebSocket: EndpointHealth(state: HealthCheckState.checking),
      ),
    );

    final binanceRest = await _capture(_healthCheckService.checkBinanceRest);
    emit(state.copyWith(binanceRest: binanceRest));

    final bybitRest = await _capture(_healthCheckService.checkBybitRest);
    emit(state.copyWith(bybitRest: bybitRest));

    final binanceWebSocket = await _capture(
      _healthCheckService.checkBinanceWebSocket,
    );
    emit(state.copyWith(binanceWebSocket: binanceWebSocket));

    final bybitWebSocket = await _capture(
      _healthCheckService.checkBybitWebSocket,
    );
    emit(
      state.copyWith(
        bybitWebSocket: bybitWebSocket,
        isChecking: false,
      ),
    );
    await _storage.write(
      MarketHealthSnapshot(
        binanceRest: state.binanceRest,
        binanceWebSocket: state.binanceWebSocket,
        bybitRest: state.bybitRest,
        bybitWebSocket: state.bybitWebSocket,
      ),
    );
  }

  Future<EndpointHealth> _capture(Future<String> Function() callback) async {
    try {
      final message = await callback();
      return EndpointHealth(
        state: HealthCheckState.success,
        message: message,
        checkedAt: DateTime.now(),
      );
    } catch (error) {
      final errorText = error.toString();
      return EndpointHealth(
        state: _stateFromError(errorText),
        message: errorText,
        checkedAt: DateTime.now(),
      );
    }
  }

  HealthCheckState _stateFromError(String errorText) {
    final normalized = errorText.toLowerCase();

    if (normalized.contains('401') ||
        normalized.contains('403') ||
        normalized.contains('unauthorized') ||
        normalized.contains('forbidden')) {
      return HealthCheckState.unauthorized;
    }

    if (normalized.contains('451') ||
        normalized.contains('restricted location') ||
        normalized.contains('block access from your country') ||
        normalized.contains('blocked')) {
      return HealthCheckState.blocked;
    }

    return HealthCheckState.failure;
  }
}
