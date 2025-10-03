import 'package:flutter/material.dart';
import 'dart:math' as math;

class OlympicRingsLoader extends StatefulWidget {
  const OlympicRingsLoader({super.key});

  @override
  State<OlympicRingsLoader> createState() => _OlympicRingsLoaderState();
}

class _OlympicRingsLoaderState extends State<OlympicRingsLoader> with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _animations;

  final Color initialRingColor = const Color(0xFFB0BEC5);
  final List<Color> ringColors = [
    Color(0xFF003087),
    Color(0xFF000000),
    Color(0xFFD81E5B),
    Color(0xFFF9A31B),
    Color(0xFF009F3D),
  ];
  final List<double> startAngles = [
    -math.pi / 2,
    -math.pi / 4,
    0,
    math.pi / 4,
    math.pi / 2,
  ];

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(5, (index) {
      return AnimationController(
        duration: Duration(milliseconds: 900),
        vsync: this,
      )..repeat();
    });

    _animations = _controllers
        .map((controller) => Tween<double>(begin: 0, end: 2 * math.pi).animate(
        CurvedAnimation(parent: controller, curve: Curves.linear)))
        .toList();
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 99, // Increased from 66 to 99 (50% larger)
        height: 75, // Increased from 50 to 75 (50% larger)
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(left: 0, top: 7.5, child: _buildAnimatedRing(0)), // Adjusted top from 5 to 7.5
            Positioned(left: 34.5, top: 7.5, child: _buildAnimatedRing(1)), // Adjusted left from 23 to 34.5
            Positioned(left: 69, top: 7.5, child: _buildAnimatedRing(2)), // Adjusted left from 46 to 69
            Positioned(left: 17.25, top: 22.5, child:_buildAnimatedRing(3)), // Adjusted left from 11.5 to 17.25, top from 15 to 22.5
            Positioned(left: 51.75, top: 22.5, child: _buildAnimatedRing(4)), // Adjusted left from 34.5 to 51.75
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedRing(int index) {
    return AnimatedBuilder(
      animation: _animations[index],
      builder: (context, child) {
        return CustomPaint(
          painter: RingPainter(
            progress: _animations[index].value,
            startAngle: startAngles[index],
            initialColor: initialRingColor,
            animationColor: ringColors[index],
          ),
          child: Container(
            width: 30, // Increased from 20 to 30 (50% larger)
            height: 30, // Increased from 20 to 30 (50% larger)
          ),
        );
      },
    );
  }
}

class RingPainter extends CustomPainter {
  final double progress;
  final double startAngle;
  final Color initialColor;
  final Color animationColor;

  RingPainter({
    required this.progress,
    required this.startAngle,
    required this.initialColor,
    required this.animationColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final strokeWidth = 3.0; // Increased from 2.0 to 3.0 for better proportion

    final backgroundPaint = Paint()
      ..color = initialColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, backgroundPaint);

    final arcPaint = Paint()
      ..color = animationColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle + progress,
      2 * math.pi / 5,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}