import '../models/candle_point.dart';
import '../models/chart_period.dart';
import '../models/exchange_connection_status.dart';
import '../models/exchange_market_ticker.dart';

abstract class ExchangeMarketDataSource {
  Stream<ExchangeConnectionStatus> get statusStream;

  Future<List<ExchangeMarketTicker>> fetchTickers();

  Future<List<CandlePoint>> fetchKlines({
    required String symbol,
    required ChartPeriod period,
  });

  Stream<ExchangeMarketTicker> subscribeTickers(List<String> symbols);

  Future<void> disconnect();
}
