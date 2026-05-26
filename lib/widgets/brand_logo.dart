import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Distinct brand mark: rounded shopping bag + accent arc (not the legacy “T” logo).
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.size = 72,
    this.darkForeground = false,
  });

  final double size;
  final bool darkForeground;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandMarkPainter(
          foreground: darkForeground ? Colors.white : const Color(0xFF1A1A1A),
          accent: AppColors.accentBlue,
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  _BrandMarkPainter({
    required this.foreground,
    required this.accent,
  });

  final Color foreground;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bagRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.18, h * 0.28, w * 0.52, h * 0.58),
      Radius.circular(w * 0.12),
    );
    final bagPaint = Paint()
      ..color = foreground
      ..style = PaintingStyle.fill;
    canvas.drawRRect(bagRect, bagPaint);

    final handlePath = Path()
      ..moveTo(w * 0.28, h * 0.28)
      ..quadraticBezierTo(w * 0.44, h * 0.08, w * 0.62, h * 0.28);
    canvas.drawPath(
      handlePath,
      Paint()
        ..color = foreground
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.07
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(
      Offset(w * 0.78, h * 0.22),
      w * 0.12,
      Paint()..color = accent,
    );

    final arcPaint = Paint()
      ..color = accent.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromLTWH(w * 0.05, h * 0.55, w * 0.5, h * 0.45),
      3.7,
      1.2,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) {
    return oldDelegate.foreground != foreground || oldDelegate.accent != accent;
  }
}
