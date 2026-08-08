import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/candle_point.dart';

class PriceHistoryChart extends StatelessWidget {
  const PriceHistoryChart({
    Key? key,
    required this.binanceCandles,
    required this.bybitCandles,
  }) : super(key: key);

  final List<CandlePoint> binanceCandles;
  final List<CandlePoint> bybitCandles;

  @override
  Widget build(BuildContext context) {
    if (binanceCandles.isEmpty && bybitCandles.isEmpty) {
      return const Center(child: Text('No chart data available.'));
    }

    return CustomPaint(
      painter: _PriceHistoryPainter(
        binanceCandles: binanceCandles,
        bybitCandles: bybitCandles,
        binanceColor: Colors.orange,
        bybitColor: Colors.cyan,
        guideColor: Theme.of(context).colorScheme.outline.withOpacity(0.24),
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _PriceHistoryPainter extends CustomPainter {
  const _PriceHistoryPainter({
    required this.binanceCandles,
    required this.bybitCandles,
    required this.binanceColor,
    required this.bybitColor,
    required this.guideColor,
  });

  final List<CandlePoint> binanceCandles;
  final List<CandlePoint> bybitCandles;
  final Color binanceColor;
  final Color bybitColor;
  final Color guideColor;

  @override
  void paint(Canvas canvas, Size size) {
    const horizontalPadding = 10.0;
    const verticalPadding = 12.0;
    final chartRect = Rect.fromLTWH(
      horizontalPadding,
      verticalPadding,
      size.width - (horizontalPadding * 2),
      size.height - (verticalPadding * 2),
    );

    final allPoints = <CandlePoint>[...binanceCandles, ...bybitCandles];
    final minPrice = allPoints.map((point) => point.low).reduce(math.min);
    final maxPrice = allPoints.map((point) => point.high).reduce(math.max);
    final priceRange =
        (maxPrice - minPrice).abs() < 0.000001 ? 1.0 : (maxPrice - minPrice);

    final guidePaint = Paint()
      ..color = guideColor
      ..strokeWidth = 1;

    for (var step = 0; step < 4; step++) {
      final y = chartRect.top + (chartRect.height / 3) * step;
      canvas.drawLine(
        Offset(chartRect.left, y),
        Offset(chartRect.right, y),
        guidePaint,
      );
    }

    _drawSeries(
      canvas,
      chartRect,
      binanceCandles,
      binanceColor,
      minPrice,
      priceRange,
    );
    _drawSeries(
      canvas,
      chartRect,
      bybitCandles,
      bybitColor,
      minPrice,
      priceRange,
    );
  }

  void _drawSeries(
    Canvas canvas,
    Rect chartRect,
    List<CandlePoint> candles,
    Color color,
    double minPrice,
    double priceRange,
  ) {
    if (candles.length < 2) {
      return;
    }

    final path = Path();
    for (var index = 0; index < candles.length; index++) {
      final candle = candles[index];
      final dx = chartRect.left +
          (chartRect.width * index / math.max(1, candles.length - 1));
      final dy = chartRect.bottom -
          ((candle.close - minPrice) / priceRange) * chartRect.height;

      if (index == 0) {
        path.moveTo(dx, dy);
      } else {
        path.lineTo(dx, dy);
      }
    }

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PriceHistoryPainter oldDelegate) {
    return oldDelegate.binanceCandles != binanceCandles ||
        oldDelegate.bybitCandles != bybitCandles ||
        oldDelegate.binanceColor != binanceColor ||
        oldDelegate.bybitColor != bybitColor ||
        oldDelegate.guideColor != guideColor;
  }
}
