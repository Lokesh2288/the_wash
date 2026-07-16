import 'package:flutter/material.dart';

class AbstractBackgroundPainter extends CustomPainter {
  final Color color;

  const AbstractBackgroundPainter({
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(.12)
      ..style = PaintingStyle.fill;

    /// Top Right Blob
    canvas.drawCircle(
      Offset(size.width * .95, size.height * .12),
      55,
      paint,
    );

    /// Bottom Left Blob
    canvas.drawCircle(
      Offset(size.width * .12, size.height * .90),
      65,
      paint,
    );

    /// Small Circle
    canvas.drawCircle(
      Offset(size.width * .75, size.height * .72),
      25,
      paint,
    );

    /// Ribbon
    final ribbon = Path();

    ribbon.moveTo(size.width * .55, 0);

    ribbon.quadraticBezierTo(
      size.width * .95,
      size.height * .15,
      size.width,
      size.height * .45,
    );

    ribbon.quadraticBezierTo(
      size.width * .88,
      size.height * .35,
      size.width * .42,
      0,
    );

    ribbon.close();

    canvas.drawPath(
      ribbon,
      paint..color = color.withOpacity(.08),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}