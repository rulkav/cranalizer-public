part of 'market_health_cubit.dart';

class MarketHealthState extends Equatable {
  const MarketHealthState({
    this.isStarted = false,
    this.isChecking = false,
    this.binanceRest = const EndpointHealth(),
    this.binanceWebSocket = const EndpointHealth(),
    this.bybitRest = const EndpointHealth(),
    this.bybitWebSocket = const EndpointHealth(),
  });

  final bool isStarted;
  final bool isChecking;
  final EndpointHealth binanceRest;
  final EndpointHealth binanceWebSocket;
  final EndpointHealth bybitRest;
  final EndpointHealth bybitWebSocket;

  MarketHealthState copyWith({
    bool? isStarted,
    bool? isChecking,
    EndpointHealth? binanceRest,
    EndpointHealth? binanceWebSocket,
    EndpointHealth? bybitRest,
    EndpointHealth? bybitWebSocket,
  }) {
    return MarketHealthState(
      isStarted: isStarted ?? this.isStarted,
      isChecking: isChecking ?? this.isChecking,
      binanceRest: binanceRest ?? this.binanceRest,
      binanceWebSocket: binanceWebSocket ?? this.binanceWebSocket,
      bybitRest: bybitRest ?? this.bybitRest,
      bybitWebSocket: bybitWebSocket ?? this.bybitWebSocket,
    );
  }

  @override
  List<Object?> get props => [
        isStarted,
        isChecking,
        binanceRest,
        binanceWebSocket,
        bybitRest,
        bybitWebSocket,
      ];

  DateTime? get latestCheckedAt {
    final timestamps = [
      binanceRest.checkedAt,
      binanceWebSocket.checkedAt,
      bybitRest.checkedAt,
      bybitWebSocket.checkedAt,
    ].whereType<DateTime>().toList();

    if (timestamps.isEmpty) {
      return null;
    }

    timestamps.sort();
    return timestamps.last;
  }

  HealthCheckState get overallState {
    final states = [
      binanceRest.state,
      binanceWebSocket.state,
      bybitRest.state,
      bybitWebSocket.state,
    ];

    if (isChecking || states.contains(HealthCheckState.checking)) {
      return HealthCheckState.checking;
    }
    if (states.contains(HealthCheckState.failure)) {
      return HealthCheckState.failure;
    }
    if (states.contains(HealthCheckState.unauthorized)) {
      return HealthCheckState.unauthorized;
    }
    if (states.contains(HealthCheckState.blocked)) {
      return HealthCheckState.blocked;
    }
    if (states.every((state) => state == HealthCheckState.success)) {
      return HealthCheckState.success;
    }
    return HealthCheckState.idle;
  }
}
