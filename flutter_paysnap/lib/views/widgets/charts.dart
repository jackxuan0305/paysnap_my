import 'dart:math';
import 'package:flutter/material.dart';
import 'package:paysnap_my/core/config.dart';

class ChartSlice {
  final double value;
  final Color color;
  final String label;

  const ChartSlice({
    required this.value,
    required this.color,
    required this.label,
  });
}

/// Lightweight custom-painted Donut Chart for Salary deduction breakdown.
class DonutChart extends StatelessWidget {
  final List<ChartSlice> slices;
  final String centerTitle;
  final String centerSubtitle;
  final double size;

  const DonutChart({
    super.key,
    required this.slices,
    required this.centerTitle,
    required this.centerSubtitle,
    this.size = 156,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              size: Size.square(size),
              painter: _DonutPainter(slices: slices),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  centerTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: p.textDark,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  centerSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: p.textMuted,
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

class _DonutPainter extends CustomPainter {
  final List<ChartSlice> slices;

  _DonutPainter({required this.slices});

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(
      0,
      (sum, s) => sum + (s.value.isFinite ? max(0, s.value) : 0),
    );
    final strokeWidth = size.width * 0.145;
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    if (!total.isFinite || total <= 0) {
      final paint = Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;
      canvas.drawArc(rect, 0, 2 * pi, false, paint);
      return;
    }

    double startAngle = -pi / 2;
    for (final s in slices) {
      if (!s.value.isFinite || s.value <= 0) continue;
      final sweep = (s.value / total) * 2 * pi;
      final paint = Paint()
        ..color = s.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, max(0.02, sweep - 0.02), false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    if (oldDelegate.slices.length != slices.length) return true;
    for (int i = 0; i < slices.length; i++) {
      if (oldDelegate.slices[i].value != slices[i].value ||
          oldDelegate.slices[i].color != slices[i].color) {
        return true;
      }
    }
    return false;
  }
}

/// Semi-circle Gauge Chart for DSR Risk Indicator (<=30% Green, 31-60% Amber, >60% Red).
class SemiCircleGaugeChart extends StatelessWidget {
  final double dsrPct;
  final String statusLabel;
  final Color statusColor;

  const SemiCircleGaugeChart({
    super.key,
    required this.dsrPct,
    required this.statusLabel,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 142,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  size: const Size(260, 142),
                  painter:
                      _GaugePainter(dsrPct: dsrPct, statusColor: statusColor),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(44, 0, 44, 14),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${(dsrPct.isFinite ? dsrPct : 0.0).toStringAsFixed(1)}%',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: statusColor,
                      letterSpacing: -1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            statusLabel,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppPalette.of(context).textDark,
            ),
          ),
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double dsrPct;
  final Color statusColor;

  _GaugePainter({required this.dsrPct, required this.statusColor});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 20.0;
    final center = Offset(size.width / 2, size.height - 16);
    final radius = min(size.width / 2 - stroke, size.height - stroke - 10);
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle colored risk zone tracks (0-30%, 30-60%, 60-100%)
    final zones = [
      (start: 0.0, sweep: 0.30, color: AppColors.success.withValues(alpha: 0.20)),
      (start: 0.30, sweep: 0.30, color: AppColors.warning.withValues(alpha: 0.20)),
      (start: 0.60, sweep: 0.40, color: AppColors.danger.withValues(alpha: 0.20)),
    ];
    for (final z in zones) {
      final p = Paint()
        ..color = z.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        rect,
        pi + z.start * pi,
        z.sweep * pi,
        false,
        p,
      );
    }

    // Active progress arc clamped cleanly to 0..100%
    final safePct = dsrPct.isFinite ? dsrPct : 0.0;
    final clamped = safePct.clamp(0.0, 100.0) / 100.0;
    if (clamped > 0) {
      final activePaint = Paint()
        ..color = statusColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, pi, clamped * pi, false, activePaint);
    }

    // Needle indicator dot on the arc
    final angle = pi + clamped * pi;
    final dotCenter = Offset(
      center.dx + radius * cos(angle),
      center.dy + radius * sin(angle),
    );
    canvas.drawCircle(dotCenter, 9, Paint()..color = Colors.white);
    canvas.drawCircle(dotCenter, 6, Paint()..color = statusColor);
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) =>
      oldDelegate.dsrPct != dsrPct || oldDelegate.statusColor != statusColor;
}

/// Clean horizontal stacked bar for Principal vs Interest ratio.
class StackedRatioBar extends StatelessWidget {
  final double firstRatio;
  final Color firstColor;
  final Color secondColor;
  final double height;

  const StackedRatioBar({
    super.key,
    required this.firstRatio,
    required this.firstColor,
    required this.secondColor,
    this.height = 14,
  });

  @override
  Widget build(BuildContext context) {
    final safeFirst = firstRatio.isFinite ? firstRatio.clamp(0.0, 1.0) : 0.0;
    final firstFlex = (safeFirst * 1000).round().clamp(1, 999);
    final secondFlex = 1000 - firstFlex;

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            if (safeFirst > 0)
              Expanded(
                flex: firstFlex,
                child: Container(color: firstColor),
              ),
            if (safeFirst < 1)
              Expanded(
                flex: secondFlex,
                child: Container(color: secondColor),
              ),
          ],
        ),
      ),
    );
  }
}
