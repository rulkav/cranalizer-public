import 'package:equatable/equatable.dart';

enum HealthCheckState {
  idle,
  checking,
  success,
  blocked,
  unauthorized,
  failure,
}

class EndpointHealth extends Equatable {
  const EndpointHealth({
    this.state = HealthCheckState.idle,
    this.message,
    this.checkedAt,
  });

  final HealthCheckState state;
  final String? message;
  final DateTime? checkedAt;

  EndpointHealth copyWith({
    HealthCheckState? state,
    String? message,
    DateTime? checkedAt,
  }) {
    return EndpointHealth(
      state: state ?? this.state,
      message: message ?? this.message,
      checkedAt: checkedAt ?? this.checkedAt,
    );
  }

  @override
  List<Object?> get props => [state, message, checkedAt];
}

extension HealthCheckStateX on HealthCheckState {
  String get label {
    switch (this) {
      case HealthCheckState.idle:
        return 'Not checked yet';
      case HealthCheckState.checking:
        return 'Checking...';
      case HealthCheckState.success:
        return 'No credentials required';
      case HealthCheckState.blocked:
        return 'Blocked';
      case HealthCheckState.unauthorized:
        return 'Unauthorized';
      case HealthCheckState.failure:
        return 'Failed';
    }
  }
}
