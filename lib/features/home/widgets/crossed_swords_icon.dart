import 'package:flutter/material.dart';

class CrossedSwordsIcon extends StatelessWidget {
  final double size;
  final Color color;

  const CrossedSwordsIcon({
    super.key,
    this.size = 20,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _CrossedSwordsPainter(color: color),
    );
  }
}

class _CrossedSwordsPainter extends CustomPainter {
  final Color color;

  _CrossedSwordsPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.width * 0.11
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final w = size.width;
    final h = size.height;

    // Blade 1 (bottom-left to top-right)
    canvas.drawLine(
      Offset(w * 0.2, h * 0.8),
      Offset(w * 0.85, h * 0.15),
      paint,
    );
    // Guard 1
    canvas.drawLine(
      Offset(w * 0.18, h * 0.62),
      Offset(w * 0.38, h * 0.82),
      paint,
    );

    // Blade 2 (bottom-right to top-left)
    canvas.drawLine(
      Offset(w * 0.8, h * 0.8),
      Offset(w * 0.15, h * 0.15),
      paint,
    );
    // Guard 2
    canvas.drawLine(
      Offset(w * 0.82, h * 0.62),
      Offset(w * 0.62, h * 0.82),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CrossedSwordsPainter oldDelegate) =>
      oldDelegate.color != color;
}
