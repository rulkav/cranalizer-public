enum ExchangeId { all, binance, bybit }

extension ExchangeIdX on ExchangeId {
  String get key {
    switch (this) {
      case ExchangeId.all:
        return 'all';
      case ExchangeId.binance:
        return 'BINANCE';
      case ExchangeId.bybit:
        return 'BYBIT';
    }
  }

  String get label {
    switch (this) {
      case ExchangeId.all:
        return 'All exchanges';
      case ExchangeId.binance:
        return 'Binance';
      case ExchangeId.bybit:
        return 'Bybit';
    }
  }
}
