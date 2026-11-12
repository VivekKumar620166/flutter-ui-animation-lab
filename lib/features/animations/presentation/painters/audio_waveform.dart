import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/constants/lab_constants.dart';

class AnimatedWaveformStrip extends StatelessWidget {
  const AnimatedWaveformStrip({
    super.key,
    required this.phase,
    required this.amplitudeFactor,
    this.barCount = 28,
  });

  final double phase;
  final double amplitudeFactor;
  final int barCount;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: LabDimens.waveformHeight,
      width: double.infinity,
      child: CustomPaint(
        painter: _WaveformPainter(
          phase: phase,
          amplitudeFactor: amplitudeFactor.clamp(0.15, 1.0),
          barCount: barCount,
          barColor: LabColors.accentCyan,
        ),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  _WaveformPainter({
    required this.phase,
    required this.amplitudeFactor,
    required this.barCount,
    required this.barColor,
  });

  final double phase;
  final double amplitudeFactor;
  final int barCount;
  final Color barColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (barCount <= 0) return;
    final slotWidth = size.width / barCount;
    final barWidth = math.max(3.0, slotWidth * 0.48);
    final centerY = size.height / 2;
    final paint = Paint()
      ..color = barColor
      ..style = PaintingStyle.fill;

    for (var i = 0; i < barCount; i++) {
      final wave = (math.sin((i * 0.45) + phase) + 1.0) * 0.5;
      final barHeight = math.max(8.0, size.height * amplitudeFactor * (0.25 + 0.75 * wave));
      final left = (i * slotWidth) + ((slotWidth - barWidth) / 2);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, centerY - (barHeight / 2), barWidth, barHeight),
        const Radius.circular(4),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.amplitudeFactor != amplitudeFactor;
}
