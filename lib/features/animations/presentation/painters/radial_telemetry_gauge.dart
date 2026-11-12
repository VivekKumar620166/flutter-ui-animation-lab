import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/constants/lab_constants.dart';

class RadialTelemetryGauge extends StatelessWidget {
  const RadialTelemetryGauge({
    super.key,
    required this.normalizedValue,
    required this.label,
  });

  final double normalizedValue;
  final String label;

  @override
  Widget build(BuildContext context) {
    final clamped = normalizedValue.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: clamped),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        return SizedBox(
          width: LabDimens.gaugeSize,
          height: LabDimens.gaugeSize,
          child: CustomPaint(
            painter: _RadialGaugePainter(
              progress: animatedValue,
              trackColor: LabColors.trackMuted,
              activeColor: animatedValue > 0.8 ? LabColors.accentAmber : LabColors.accentCyan,
              needleColor: LabColors.textPrimary,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 28),
                  Text(
                    '${(animatedValue * 100).round()}%',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: LabColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: LabColors.textMuted,
                        ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RadialGaugePainter extends CustomPainter {
  _RadialGaugePainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
    required this.needleColor,
  });

  final double progress;
  final Color trackColor;
  final Color activeColor;
  final Color needleColor;

  static const double _startAngle = 0.75 * math.pi;
  static const double _totalSweep = 1.5 * math.pi;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.41;
    final arcRect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arcRect, _startAngle, _totalSweep, false, trackPaint);
    canvas.drawArc(arcRect, _startAngle, _totalSweep * progress, false, activePaint);

    final needleAngle = _startAngle + (_totalSweep * progress);
    final needleTip = Offset(
      center.dx + (radius - 20) * math.cos(needleAngle),
      center.dy + (radius - 20) * math.sin(needleAngle),
    );
    final needlePaint = Paint()
      ..color = needleColor
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(center, needleTip, needlePaint);
    canvas.drawCircle(center, 6, Paint()..color = activeColor);
  }

  @override
  bool shouldRepaint(covariant _RadialGaugePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.activeColor != activeColor;
}
