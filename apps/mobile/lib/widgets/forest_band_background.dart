import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Paints the subtle 3% opacity weave grid texture from DESIGN.md §2.5
/// over a deep forest-900 surface.
class WeavePatternPainter extends CustomPainter {
  const WeavePatternPainter({this.opacity = 0.03});

  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(opacity)
      ..strokeWidth = 1.0;

    const step = 6.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant WeavePatternPainter oldDelegate) =>
      oldDelegate.opacity != opacity;
}

/// Paints the five dye-coloured threads drifting across the forest band
/// (DESIGN.md §4 Hero threads).
class HeroThreadsPainter extends CustomPainter {
  const HeroThreadsPainter({
    required this.progress,
    this.opacity = 0.28,
  });

  final double progress;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final dyes = ThreadLoopColors.fabricDyes;
    final phase = progress * math.pi * 2;

    for (int i = 0; i < dyes.length; i++) {
      final paint = Paint()
        ..color = dyes[i].withOpacity(opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;

      final baseY = size.height * (0.22 + i * 0.14);
      final amp = 14.0 + (i % 3) * 6.0;
      final path = Path();

      for (double x = -16; x <= size.width + 16; x += 12) {
        final normX = x / math.max(size.width, 1);
        final y = baseY +
            math.sin(normX * math.pi * 2.2 + phase + i * 0.85) * amp +
            math.cos(normX * math.pi * 1.1 - phase * 0.5 + i) * (amp * 0.4);
        if (x == -16) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant HeroThreadsPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.opacity != opacity;
}
