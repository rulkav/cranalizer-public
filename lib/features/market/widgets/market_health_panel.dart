import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../cubits/market_health_cubit.dart';
import '../models/health_check_result.dart';

class MarketHealthPanel extends StatefulWidget {
  const MarketHealthPanel({Key? key}) : super(key: key);

  @override
  State<MarketHealthPanel> createState() => _MarketHealthPanelState();
}

class _MarketHealthPanelState extends State<MarketHealthPanel> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cubit = context.read<MarketHealthCubit>();
      if (!cubit.state.isStarted && !cubit.state.isChecking) {
        cubit.run();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MarketHealthCubit, MarketHealthState>(
      builder: (context, state) {
        final checkedAt = state.latestCheckedAt;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color:
                Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'API Health Check',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: state.isChecking
                        ? null
                        : context.read<MarketHealthCubit>().run,
                    icon: state.isChecking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.health_and_safety_outlined),
                    label: Text(state.isStarted ? 'Recheck' : 'Run Check'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Public REST and WebSocket market endpoints. No API keys should be required.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (checkedAt != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Last check: ${DateFormat('yyyy-MM-dd HH:mm:ss').format(checkedAt)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
              const SizedBox(height: 16),
              _HealthRow(label: 'Binance REST', health: state.binanceRest),
              const SizedBox(height: 10),
              _HealthRow(label: 'Binance WS', health: state.binanceWebSocket),
              const SizedBox(height: 10),
              _HealthRow(label: 'Bybit REST', health: state.bybitRest),
              const SizedBox(height: 10),
              _HealthRow(label: 'Bybit WS', health: state.bybitWebSocket),
            ],
          ),
        );
      },
    );
  }
}

class _HealthRow extends StatelessWidget {
  const _HealthRow({
    required this.label,
    required this.health,
  });

  final String label;
  final EndpointHealth health;

  @override
  Widget build(BuildContext context) {
    final color = _colorForState(context, health.state);
    final icon = _iconForState(health.state);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                health.state.label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              if (health.message != null) ...[
                const SizedBox(height: 2),
                Text(
                  health.message!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ] else
                Text(
                  _defaultMessage(health.state),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  IconData _iconForState(HealthCheckState state) {
    switch (state) {
      case HealthCheckState.idle:
        return Icons.radio_button_unchecked;
      case HealthCheckState.checking:
        return Icons.sync;
      case HealthCheckState.success:
        return Icons.verified;
      case HealthCheckState.blocked:
        return Icons.gpp_bad_outlined;
      case HealthCheckState.unauthorized:
        return Icons.lock_outline;
      case HealthCheckState.failure:
        return Icons.error;
    }
  }

  Color _colorForState(BuildContext context, HealthCheckState state) {
    switch (state) {
      case HealthCheckState.idle:
        return Theme.of(context).colorScheme.outline;
      case HealthCheckState.checking:
        return Colors.orange;
      case HealthCheckState.success:
        return Colors.green;
      case HealthCheckState.blocked:
        return Colors.deepOrange;
      case HealthCheckState.unauthorized:
        return Theme.of(context).colorScheme.error;
      case HealthCheckState.failure:
        return Theme.of(context).colorScheme.error;
    }
  }

  String _defaultMessage(HealthCheckState state) {
    switch (state) {
      case HealthCheckState.idle:
        return 'Check has not been run yet.';
      case HealthCheckState.checking:
        return 'Trying public endpoint now.';
      case HealthCheckState.success:
        return 'Public endpoint responded successfully without credentials.';
      case HealthCheckState.blocked:
        return 'Endpoint is reachable but blocked by region or policy.';
      case HealthCheckState.unauthorized:
        return 'Endpoint responded but rejected the request.';
      case HealthCheckState.failure:
        return 'Endpoint did not respond successfully.';
    }
  }
}
