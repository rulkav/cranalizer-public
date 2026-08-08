enum ExchangeConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
  error,
}

extension ExchangeConnectionStatusX on ExchangeConnectionStatus {
  String get label {
    switch (this) {
      case ExchangeConnectionStatus.disconnected:
        return 'Offline';
      case ExchangeConnectionStatus.connecting:
        return 'Connecting';
      case ExchangeConnectionStatus.connected:
        return 'Live';
      case ExchangeConnectionStatus.reconnecting:
        return 'Reconnecting';
      case ExchangeConnectionStatus.error:
        return 'Error';
    }
  }
}
