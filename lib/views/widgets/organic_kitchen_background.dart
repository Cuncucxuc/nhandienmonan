import 'dart:math' as math;

import 'package:flutter/material.dart';

class OrganicKitchenBackground extends StatelessWidget {
  final Widget child;
  final bool showBottomLeaves;

  const OrganicKitchenBackground({
    super.key,
    required this.child,
    this.showBottomLeaves = true,
  });

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFFEDF9F0), Color(0xFFF8FDF9), Color(0xFFF1FBF3)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _OrganicWavesPainter(showBottomLeaves: showBottomLeaves),
            ),
          ),
        ),
        child,
      ],
    ),
  );
}

class _OrganicWavesPainter extends CustomPainter {
  final bool showBottomLeaves;

  const _OrganicWavesPainter({required this.showBottomLeaves});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final p1 = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.44, 0)
      ..cubicTo(w * 0.38, h * 0.075, w * 0.25, h * 0.055, w * 0.16, h * 0.12)
      ..cubicTo(w * 0.09, h * 0.17, w * 0.04, h * 0.18, 0, h * 0.20)
      ..close();
    canvas.drawPath(
      p1,
      Paint()..color = const Color(0xFFD5F2CC).withValues(alpha: 0.72),
    );

    final p2 = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.35, 0)
      ..cubicTo(w * 0.31, h * 0.055, w * 0.21, h * 0.025, w * 0.12, h * 0.07)
      ..cubicTo(w * 0.06, h * 0.10, w * 0.02, h * 0.12, 0, h * 0.13)
      ..close();
    canvas.drawPath(
      p2,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFB3E69E), Color(0xFF9DDD85)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(0, 0, w * 0.36, h * 0.14)),
    );

    final p3 = Path()
      ..moveTo(w, 0)
      ..lineTo(w * 0.80, 0)
      ..cubicTo(w * 0.78, h * 0.05, w * 0.84, h * 0.075, w * 0.89, h * 0.11)
      ..cubicTo(w * 0.94, h * 0.14, w * 0.98, h * 0.14, w, h * 0.15)
      ..close();
    canvas.drawPath(
      p3,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFFBCEBA9).withValues(alpha: 0.75),
            const Color(0xFFD9F5D0).withValues(alpha: 0.6),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ).createShader(Rect.fromLTWH(w * 0.72, 0, w * 0.28, h * 0.16)),
    );

    canvas.drawCircle(
      Offset(w * 0.5, h * 0.33),
      w * 0.52,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                const Color(0xFFD9F7D4).withValues(alpha: 0.55),
                const Color(0xFFD9F7D4).withValues(alpha: 0.0),
              ],
            ).createShader(
              Rect.fromCircle(
                center: Offset(w * 0.5, h * 0.33),
                radius: w * 0.52,
              ),
            ),
    );

    final p4 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.90)
      ..cubicTo(w * 0.10, h * 0.92, w * 0.17, h * 0.955, w * 0.27, h * 0.955)
      ..cubicTo(w * 0.36, h * 0.955, w * 0.42, h * 0.975, w * 0.48, h)
      ..close();
    canvas.drawPath(
      p4,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFFB6E7A3).withValues(alpha: 0.72),
            const Color(0xFFD9F5D1).withValues(alpha: 0.55),
          ],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ).createShader(Rect.fromLTWH(0, h * 0.88, w * 0.48, h * 0.12)),
    );

    final p5 = Path()
      ..moveTo(w, h)
      ..lineTo(w * 0.68, h)
      ..cubicTo(w * 0.74, h * 0.945, w * 0.83, h * 0.96, w * 0.90, h * 0.93)
      ..cubicTo(w * 0.95, h * 0.91, w * 0.98, h * 0.895, w, h * 0.885)
      ..close();
    canvas.drawPath(
      p5,
      Paint()..color = const Color(0xFFCCF0C2).withValues(alpha: 0.75),
    );

    if (showBottomLeaves) {
      _drawLeaf(
        canvas,
        center: Offset(w * 0.085, h * 0.935),
        length: 26,
        width: 13,
        angle: -math.pi * 0.68,
        colorStart: const Color(0xFF7FD14B),
        colorEnd: const Color(0xFF2E8F3E),
      );
      _drawLeaf(
        canvas,
        center: Offset(w * 0.138, h * 0.948),
        length: 22,
        width: 11,
        angle: -math.pi * 0.28,
        colorStart: const Color(0xFF8FDC55),
        colorEnd: const Color(0xFF399E44),
      );
    }
  }

  void _drawLeaf(
    Canvas canvas, {
    required Offset center,
    required double length,
    required double width,
    required double angle,
    required Color colorStart,
    required Color colorEnd,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    final leafPath = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(length * 0.45, -width, length, 0)
      ..quadraticBezierTo(length * 0.45, width, 0, 0)
      ..close();

    canvas.drawPath(
      leafPath,
      Paint()
        ..shader = LinearGradient(
          colors: [colorStart, colorEnd],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ).createShader(Rect.fromLTWH(0, -width, length, width * 2)),
    );
    canvas.drawLine(
      Offset(length * 0.12, 0),
      Offset(length * 0.82, 0),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.42)
        ..strokeWidth = 1.1
        ..style = PaintingStyle.stroke,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OrganicWavesPainter oldDelegate) =>
      oldDelegate.showBottomLeaves != showBottomLeaves;
}

class FreshAccentSparkles extends StatelessWidget {
  final bool flipHorizontal;
  final double size;

  const FreshAccentSparkles({
    super.key,
    this.flipHorizontal = false,
    this.size = 28,
  });

  @override
  Widget build(BuildContext context) => Transform.scale(
    scaleX: flipHorizontal ? -1 : 1,
    child: CustomPaint(size: Size(size, size), painter: _SparklesPainter()),
  );
}

class _SparklesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1F7A3E)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.15, size.height * 0.42),
      Offset(size.width * 0.48, size.height * 0.08),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 0.30, size.height * 0.65),
      Offset(size.width * 0.85, size.height * 0.32),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 0.38, size.height * 0.88),
      Offset(size.width * 0.92, size.height * 0.78),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class FloatingFreshLeaves extends StatelessWidget {
  final bool flipHorizontal;

  const FloatingFreshLeaves({super.key, this.flipHorizontal = false});

  @override
  Widget build(BuildContext context) => Transform.scale(
    scaleX: flipHorizontal ? -1 : 1,
    child: CustomPaint(
      size: const Size(34, 34),
      painter: _FloatingLeavesPainter(),
    ),
  );
}

class _FloatingLeavesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    _paintLeaf(
      canvas,
      origin: Offset(size.width * 0.72, size.height * 0.56),
      length: 19,
      width: 6.5,
      angle: -2.25,
      color: const Color(0xFF56B847),
    );
    _paintLeaf(
      canvas,
      origin: Offset(size.width * 0.65, size.height * 0.86),
      length: 16,
      width: 5.5,
      angle: -2.85,
      color: const Color(0xFF77CA57),
    );
  }

  void _paintLeaf(
    Canvas canvas, {
    required Offset origin,
    required double length,
    required double width,
    required double angle,
    required Color color,
  }) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(length * 0.5, -width, length, 0)
      ..quadraticBezierTo(length * 0.5, width, 0, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
