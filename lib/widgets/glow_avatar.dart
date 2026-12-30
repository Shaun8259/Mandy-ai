import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';

class GlowAvatar extends StatefulWidget {
  const GlowAvatar({super.key, this.size = 220, this.listening = false, this.speaking = false});
  final double size;
  final bool listening;
  final bool speaking;
  @override
  State<GlowAvatar> createState() => _GlowAvatarState();
}
class _GlowAvatarState extends State<GlowAvatar> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat(reverse: true);
  @override
  void dispose() { c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (_, __) {
      final active = widget.listening || widget.speaking;
      final glow = active ? 16 + c.value * 25 : 9 + c.value * 9;
      final pulse = active ? 1 + c.value * .018 : 1 + c.value * .007;
      return Transform.scale(
        scale: pulse,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [pink.withOpacity(.22), pink.withOpacity(.015)]),
            border: Border.all(color: pink.withOpacity(.76 + c.value * .2), width: 1.5),
            boxShadow: [
              BoxShadow(color: pink.withOpacity(active ? .27 + c.value * .2 : .2 + c.value * .13), blurRadius: glow, spreadRadius: active ? 3 : 1),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _AvatarPulsePainter(progress: c.value, active: active)),
              Padding(
                padding: const EdgeInsets.all(7),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/mandy_original.webp',
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -.82),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _AvatarPulsePainter extends CustomPainter {
  const _AvatarPulsePainter({required this.progress, required this.active});
  final double progress;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * .45;
    for (var i = 0; i < 48; i++) {
      final angle = i * 2 * 3.141592653589793 / 48;
      final wave = .5 + .5 * math.sin(progress * 2 * math.pi + i * .47);
      final length = active ? 2 + wave * (i % 4 == 0 ? 5 : 2) : (i % 4 == 0 ? 2 : 1);
      final start = Offset(center.dx + radius * math.cos(angle), center.dy + radius * math.sin(angle));
      final end = Offset(center.dx + (radius + length) * math.cos(angle), center.dy + (radius + length) * math.sin(angle));
      final paint = Paint()
        ..color = pink.withOpacity(active ? .24 + wave * .68 : (i % 4 == 0 ? .38 : .16))
        ..strokeWidth = i % 4 == 0 ? 1.5 : 1
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AvatarPulsePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.active != active;
}
