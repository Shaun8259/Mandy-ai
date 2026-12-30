import 'dart:math';
import 'package:flutter/material.dart';
import '../theme.dart';

class PetalBackground extends StatefulWidget {
  const PetalBackground({super.key, required this.child});
  final Widget child;
  @override
  State<PetalBackground> createState() => _PetalBackgroundState();
}

class _PetalBackgroundState extends State<PetalBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 34))
        ..repeat();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Theme.of(context).scaffoldBackgroundColor,
                  Color.lerp(ink, pink, .065)!,
                  ink,
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
            child: RepaintBoundary(
                child: AnimatedBuilder(
          animation: controller,
          builder: (_, __) =>
              CustomPaint(painter: PetalPainter(controller.value)),
        ))),
        widget.child,
      ]);
}

class PetalPainter extends CustomPainter {
  PetalPainter(this.progress);
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    // Positioned.fill can briefly receive an empty size while the app is
    // mounting or switching routes. Modulo by a zero canvas width produces
    // NaN, which CoreGraphics rejects when the petals are drawn.
    if (!size.width.isFinite ||
        !size.height.isFinite ||
        size.width <= 0 ||
        size.height <= 0 ||
        !progress.isFinite) {
      return;
    }

    final random = Random(19);
    for (var i = 0; i < 22; i++) {
      final seedX = random.nextDouble();
      final seedY = random.nextDouble();
      final sway = 13 + random.nextDouble() * 16;
      final speed = .58 + random.nextDouble() * .48;
      final x = (seedX * size.width + sin(progress * 2 * pi + i * .68) * sway) %
          size.width;
      final y = ((seedY * size.height + progress * (size.height + 55) * speed) %
              (size.height + 38)) -
          19;
      final angle = progress * 2 * pi + i * .43;
      final width = 5 + random.nextDouble() * 4;
      final height = width * (1.55 + random.nextDouble() * .35);
      final alpha = .13 + random.nextDouble() * .12;
      final paint = Paint()..color = pink.withOpacity(alpha);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      final petal = Path()
        ..moveTo(0, -height / 2)
        ..quadraticBezierTo(width / 2, -height / 5, 0, height / 2)
        ..quadraticBezierTo(-width / 2, -height / 5, 0, -height / 2)
        ..close();
      canvas.drawPath(petal, paint);
      canvas.drawLine(
          Offset(0, -height * .32),
          Offset(0, height * .3),
          Paint()
            ..color = softPink.withOpacity(alpha * .55)
            ..strokeWidth = .7
            ..strokeCap = StrokeCap.round);
      canvas.restore();
    }
    for (var i = 0; i < 5; i++) {
      final phase = progress * 2 * pi + i * 1.26;
      final x = size.width * (.12 + (i % 3) * .37) + sin(phase) * 5;
      final y = size.height * ((i * .217 + .13) % 1);
      final glow = .14 + ((sin(phase) + 1) / 2) * .22;
      final center = Offset(x, y);
      final sparklePaint = Paint()
        ..color = softPink.withOpacity(glow)
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
          center.translate(-3.5, 0), center.translate(3.5, 0), sparklePaint);
      canvas.drawLine(
          center.translate(0, -3.5), center.translate(0, 3.5), sparklePaint);
    }
  }

  @override
  bool shouldRepaint(covariant PetalPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
