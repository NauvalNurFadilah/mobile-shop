import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class CinaxLogo extends StatelessWidget {
  final double size;
  final bool inverted;

  const CinaxLogo({super.key, this.size = 64, this.inverted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: inverted ? null : AppColors.primaryGradient,
        color: inverted ? AppColors.white.withValues(alpha: 0.16) : null,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: inverted ? AppColors.white.withValues(alpha: 0.55) : Colors.transparent,
          width: 1.6,
        ),
        boxShadow: inverted
            ? null
            : [
                BoxShadow(
                  color: AppColors.primaryPurple.withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.52, size * 0.58),
          painter: _CinaxLoopPainter(color: AppColors.white),
        ),
      ),
    );
  }
}

class _CinaxLoopPainter extends CustomPainter {
  final Color color;
  _CinaxLoopPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.16
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final topRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.30),
      width: w * 0.62,
      height: h * 0.38,
    );
    final bottomRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.70),
      width: w * 0.68,
      height: h * 0.42,
    );

    canvas.drawRRect(RRect.fromRectAndRadius(topRect, Radius.circular(w * 0.32)), stroke);
    canvas.drawRRect(RRect.fromRectAndRadius(bottomRect, Radius.circular(w * 0.34)), stroke);
  }

  @override
  bool shouldRepaint(covariant _CinaxLoopPainter oldDelegate) => oldDelegate.color != color;
}
