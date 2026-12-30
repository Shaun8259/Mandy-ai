import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/voice_service.dart';
import '../theme.dart';

void showVoiceAccessError(BuildContext context, Object error) {
  final failure = error is VoiceAccessException
      ? error
      : const VoiceAccessException('Could not start voice input. Try again.');
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(failure.message),
    action: failure.openSettings
        ? SnackBarAction(
            label: 'Settings',
            onPressed: () async {
              if (!await openAppSettings() && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text(
                      'Open MANDY in your device settings to manage access.'),
                ));
              }
            },
          )
        : null,
  ));
}

class MandyPageRoute<T> extends PageRouteBuilder<T> {
  MandyPageRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 360),
          reverseTransitionDuration: const Duration(milliseconds: 280),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curve =
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
            return FadeTransition(
              opacity: curve,
              child: SlideTransition(
                position: Tween<Offset>(
                        begin: const Offset(.04, .012), end: Offset.zero)
                    .animate(curve),
                child: child,
              ),
            );
          },
        );
}

class MandyPanel extends StatelessWidget {
  const MandyPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.glow = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool glow;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [panel2.withOpacity(.93), panel.withOpacity(.96)],
          ),
          border: Border.all(color: pink.withOpacity(glow ? .56 : .24)),
          boxShadow: glow
              ? [
                  BoxShadow(
                      color: pink.withOpacity(.12),
                      blurRadius: 24,
                      spreadRadius: 1)
                ]
              : const [],
        ),
        child: child,
      );
}

class MandyAvatarBadge extends StatelessWidget {
  const MandyAvatarBadge({super.key, this.size = 42, this.partner = false});

  final double size;
  final bool partner;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: pink.withOpacity(.86), width: 1.4),
          boxShadow: [BoxShadow(color: pink.withOpacity(.18), blurRadius: 12)],
        ),
        child: ClipOval(
          child: Image.asset(
            partner
                ? 'assets/images/boyfriend_original.webp'
                : 'assets/images/mandy_original.webp',
            fit: BoxFit.cover,
            alignment: const Alignment(0, -.82),
          ),
        ),
      );
}

class MandyWaveform extends StatefulWidget {
  const MandyWaveform(
      {super.key, this.active = false, this.height = 34, this.count = 23});

  final bool active;
  final double height;
  final int count;

  @override
  State<MandyWaveform> createState() => _MandyWaveformState();
}

class _MandyWaveformState extends State<MandyWaveform>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => SizedBox(
          height: widget.height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(widget.count, (index) {
              final base = .22 + ((index * 17) % 9) / 13;
              final pulse = widget.active ? .45 + _controller.value * .55 : .3;
              final barHeight = widget.height * base * pulse;
              return Container(
                width: 3,
                height: barHeight.clamp(4, widget.height),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: pink.withOpacity(.48 + pulse * .48),
                  boxShadow: widget.active
                      ? [BoxShadow(color: pink.withOpacity(.42), blurRadius: 7)]
                      : const [],
                ),
              );
            }),
          ),
        ),
      );
}

class MandyIconButton extends StatelessWidget {
  const MandyIconButton(
      {super.key, required this.icon, required this.onTap, this.size = 42});

  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(size),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: panel.withOpacity(.8),
            border: Border.all(color: pink.withOpacity(.3)),
          ),
          child: Icon(icon, color: softPink, size: 20),
        ),
      );
}

class MandyTypingIndicator extends StatefulWidget {
  const MandyTypingIndicator({super.key});
  @override
  State<MandyTypingIndicator> createState() => _MandyTypingIndicatorState();
}

class _MandyTypingIndicatorState extends State<MandyTypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 820))
    ..repeat();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (index) {
              final phase = (_controller.value + index / 3) % 1;
              final lift = phase < .5 ? phase * 6 : (1 - phase) * 6;
              return Transform.translate(
                offset: Offset(0, -lift),
                child: Container(
                  width: 5,
                  height: 5,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                      color: pink.withOpacity(.48 + lift * .16),
                      shape: BoxShape.circle),
                ),
              );
            })),
      );
}
