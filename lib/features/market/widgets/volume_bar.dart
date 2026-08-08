import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class VolumeBar extends StatelessWidget {
  const VolumeBar({
    Key? key,
    required this.binanceVolume,
    required this.bybitVolume,
    required this.maxVolume,
  }) : super(key: key);

  final double binanceVolume;
  final double bybitVolume;
  final double maxVolume;

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.compactCurrency(
      symbol: '\$',
      decimalDigits: 2,
    );
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surface.withOpacity(0.45),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '24h sell volume',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 108,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: _ExchangeVolumeColumn(
                    label: 'Binance',
                    value: binanceVolume,
                    maxVolume: maxVolume,
                    color: const Color(0xFFF3BA2F),
                    formattedValue: formatter.format(binanceVolume),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ExchangeVolumeColumn(
                    label: 'Bybit',
                    value: bybitVolume,
                    maxVolume: maxVolume,
                    color: const Color(0xFF38BDF8),
                    formattedValue: formatter.format(bybitVolume),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExchangeVolumeColumn extends StatelessWidget {
  const _ExchangeVolumeColumn({
    required this.label,
    required this.value,
    required this.maxVolume,
    required this.color,
    required this.formattedValue,
  });

  final String label;
  final double value;
  final double maxVolume;
  final Color color;
  final String formattedValue;

  @override
  Widget build(BuildContext context) {
    final heightFactor =
        maxVolume <= 0 ? 0.0 : (value / maxVolume).clamp(0.08, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          formattedValue,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              heightFactor: value <= 0 ? 0.04 : heightFactor,
              widthFactor: 0.7,
              alignment: Alignment.bottomCenter,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
