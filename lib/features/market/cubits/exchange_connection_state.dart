part of 'exchange_connection_cubit.dart';

class ExchangeConnectionState extends Equatable {
  const ExchangeConnectionState({
    this.binance = ExchangeConnectionStatus.disconnected,
    this.bybit = ExchangeConnectionStatus.disconnected,
  });

  final ExchangeConnectionStatus binance;
  final ExchangeConnectionStatus bybit;

  ExchangeConnectionState copyWith({
    ExchangeConnectionStatus? binance,
    ExchangeConnectionStatus? bybit,
  }) {
    return ExchangeConnectionState(
      binance: binance ?? this.binance,
      bybit: bybit ?? this.bybit,
    );
  }

  @override
  List<Object?> get props => [binance, bybit];
}
