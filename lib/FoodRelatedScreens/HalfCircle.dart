import 'package:flutter/material.dart';
import 'dart:math';

class HalfCircleProgressBar extends StatelessWidget {
  final double value; // 0 to 100
  final List<List<dynamic>> segments;

  const HalfCircleProgressBar({
    super.key,
    required this.value,
    required this.segments,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(220, 100),
      painter: _HalfCirclePainter(value, segments,
        Theme.of(context).primaryColor, // pass the color here
      ),
    );
  }


}

class _HalfCirclePainter extends CustomPainter {
  final double value;
  final List<List<dynamic>> segments;
  final Color textColor;

  _HalfCirclePainter(this.value, this.segments, this.textColor);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = size.width / 2;
    final strokeWidth = 20.0;
    final rect = Rect.fromCircle(center: center, radius: radius - strokeWidth / 2);

    for (var segment in segments) {
      final startAngle = pi * (segment[0] as double);
      final sweepAngle = pi * ((segment[1] as double) - (segment[0] as double));
      final paint = Paint()
        ..color = segment[2] as Color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(rect, pi + startAngle, sweepAngle, false, paint);
    }

    final textPainter = TextPainter(
      text: TextSpan(
        // text: value.toInt().toString(),
        text: value >= 100 ? "✔" : "${value.toStringAsFixed(1)}%",
        style: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(
      canvas,
      Offset(center.dx - textPainter.width / 2, center.dy - radius / 2.0),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
