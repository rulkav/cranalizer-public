import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/health_check_result.dart';

abstract class MarketHealthStorage {
  Future<MarketHealthSnapshot?> read();

  Future<void> write(MarketHealthSnapshot snapshot);
}

class MarketHealthSnapshot {
  const MarketHealthSnapshot({
    required this.binanceRest,
    required this.binanceWebSocket,
    required this.bybitRest,
    required this.bybitWebSocket,
  });

  final EndpointHealth binanceRest;
  final EndpointHealth binanceWebSocket;
  final EndpointHealth bybitRest;
  final EndpointHealth bybitWebSocket;
}

class MarketHealthStorageImpl implements MarketHealthStorage {
  MarketHealthStorageImpl(this._preferences);

  static const _key = 'market_health_snapshot_v1';

  final SharedPreferences _preferences;

  @override
  Future<MarketHealthSnapshot?> read() async {
    final raw = _preferences.getString(_key);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    final data = jsonDecode(raw) as Map<String, dynamic>;
    return MarketHealthSnapshot(
      binanceRest:
          _decodeEndpoint(data['binanceRest'] as Map<String, dynamic>?),
      binanceWebSocket: _decodeEndpoint(
        data['binanceWebSocket'] as Map<String, dynamic>?,
      ),
      bybitRest: _decodeEndpoint(data['bybitRest'] as Map<String, dynamic>?),
      bybitWebSocket: _decodeEndpoint(
        data['bybitWebSocket'] as Map<String, dynamic>?,
      ),
    );
  }

  @override
  Future<void> write(MarketHealthSnapshot snapshot) async {
    final encoded = jsonEncode({
      'binanceRest': _encodeEndpoint(snapshot.binanceRest),
      'binanceWebSocket': _encodeEndpoint(snapshot.binanceWebSocket),
      'bybitRest': _encodeEndpoint(snapshot.bybitRest),
      'bybitWebSocket': _encodeEndpoint(snapshot.bybitWebSocket),
    });
    await _preferences.setString(_key, encoded);
  }

  EndpointHealth _decodeEndpoint(Map<String, dynamic>? data) {
    if (data == null) {
      return const EndpointHealth();
    }

    return EndpointHealth(
      state: HealthCheckState.values[data['state'] as int? ?? 0],
      message: data['message'] as String?,
      checkedAt: data['checkedAt'] == null
          ? null
          : DateTime.tryParse(data['checkedAt'] as String),
    );
  }

  Map<String, dynamic> _encodeEndpoint(EndpointHealth health) {
    return {
      'state': health.state.index,
      'message': health.message,
      'checkedAt': health.checkedAt?.toIso8601String(),
    };
  }
}
