import 'package:flutter/material.dart';

import '../models/exchange_connection_status.dart';

class ConnectionStatusChip extends StatelessWidget {
  const ConnectionStatusChip({
    Key? key,
    required this.label,
    required this.status,
  }) : super(key: key);

  final String label;
  final ExchangeConnectionStatus status;

  @override
  Widget build(BuildContext context) {
    final color = _colorForStatus(status, context.colorScheme);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            '$label: ${status.label}',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }

  Color _colorForStatus(ExchangeConnectionStatus status, ColorScheme scheme) {
    switch (status) {
      case ExchangeConnectionStatus.connected:
        return Colors.green;
      case ExchangeConnectionStatus.connecting:
      case ExchangeConnectionStatus.reconnecting:
        return Colors.orange;
      case ExchangeConnectionStatus.error:
        return scheme.error;
      case ExchangeConnectionStatus.disconnected:
        return scheme.outline;
    }
  }
}

extension on BuildContext {
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
}
