import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/firebase_service.dart';
import '../theme.dart';
import '../widgets/mandy_ui.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen(
      {super.key, required this.onOpenMemory, required this.onOpenChat});
  final VoidCallback onOpenMemory;
  final VoidCallback onOpenChat;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String language = 'auto';

  @override
  void initState() {
    super.initState();
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    try {
      final preferences = await FirebaseService.instance.getChatPreferences();
      if (mounted)
        setState(
            () => language = preferences['language']?.toString() ?? 'auto');
    } catch (_) {}
  }

  Future<void> _chooseLanguage() async {
    const choices = <String, String>{
      'auto': 'Automatic (follow your message)',
      'English': 'English',
      'Tamil': 'Tamil',
      'Tanglish': 'Tanglish',
    };
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        backgroundColor: panel2,
        title: const Text('Chat language'),
        children: choices.entries
            .map((entry) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(dialogContext, entry.key),
                  child: Row(children: [
                    Expanded(child: Text(entry.value)),
                    if (entry.key == language)
                      Icon(Icons.check_rounded, color: pink),
                  ]),
                ))
            .toList(),
      ),
    );
    if (selected == null) return;
    try {
      await FirebaseService.instance
          .saveChatPreferences({'language': selected});
      if (mounted) setState(() => language = selected);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save your chat language.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            children: [
              const Center(
                  child: Text('Customize your MANDY',
                      style: TextStyle(color: Colors.white60))),
              const SizedBox(height: 22),
              _SettingRow(
                  icon: Icons.palette_outlined,
                  title: 'Appearance',
                  detail: '${mandyPalette.name} · Choose a theme',
                  onTap: () => Navigator.push(
                      context,
                      MandyPageRoute<void>(
                          builder: (_) => const ThemeChooserScreen()))),
              _SettingRow(
                  icon: Icons.mic_none_rounded,
                  title: 'Voice',
                  detail: 'MANDY voice and voice mode',
                  onTap: () => _info(context, 'Voice',
                      'Use Voice from the bottom navigation to talk with MANDY. Available voices depend on your device.')),
              _SettingRow(
                  icon: Icons.shield_outlined,
                  title: 'App permissions',
                  detail: 'Manage microphone and speech access',
                  onTap: () async {
                    if (!await openAppSettings() && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                'Open MANDY in your device settings to manage permissions.')),
                      );
                    }
                  }),
              _SettingRow(
                  icon: Icons.translate_rounded,
                  title: 'Language',
                  detail: _languageName(language),
                  onTap: _chooseLanguage),
              _SettingRow(
                  icon: Icons.favorite_border_rounded,
                  title: 'Memory',
                  detail: 'Manage personal memories and shared references',
                  onTap: widget.onOpenMemory),
              _SettingRow(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'Chat History',
                  detail: 'View or start a conversation',
                  onTap: widget.onOpenChat),
              const SizedBox(height: 20),
              MandyPanel(
                  glow: true,
                  child: Row(children: [
                    Icon(Icons.auto_awesome, color: pink),
                    const SizedBox(width: 12),
                    const Expanded(
                        child: Text(
                            'Your selected theme is saved on this device.'))
                  ])),
            ]),
      );

  String _languageName(String value) => switch (value) {
        'English' => 'English',
        'Tamil' => 'Tamil',
        'Tanglish' => 'Tanglish',
        _ => 'Automatic · English, Tamil or Tanglish',
      };

  static void _info(BuildContext context, String title, String text) =>
      showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
                  backgroundColor: panel2,
                  title: Text(title),
                  content: Text(text),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('OK'))
                  ]));
}

class ThemeChooserScreen extends StatefulWidget {
  const ThemeChooserScreen({super.key});

  @override
  State<ThemeChooserScreen> createState() => _ThemeChooserScreenState();
}

class _ThemeChooserScreenState extends State<ThemeChooserScreen> {
  bool _saving = false;

  Future<void> _apply(MandyPalette palette) async {
    if (_saving || mandyPalette.id == palette.id) return;
    setState(() => _saving = true);
    try {
      await MandyThemeController.select(palette);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not save your theme. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(title: const Text('Choose a Theme')),
        body: ListView(padding: const EdgeInsets.all(18), children: [
          const Text('Make MANDY feel like yours',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 22),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: mandyPalettes.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: .94),
            itemBuilder: (context, index) {
              final theme = mandyPalettes[index];
              return ValueListenableBuilder<MandyPalette>(
                valueListenable: activeMandyPalette,
                builder: (context, selected, _) {
                  final isSelected = selected.id == theme.id;
                  return AnimatedScale(
                    scale: isSelected ? 1 : .985,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: _saving ? null : () => _apply(theme),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          color: theme.background,
                          border: Border.all(
                              color: isSelected
                                  ? theme.accent
                                  : theme.accent.withOpacity(.35),
                              width: isSelected ? 2 : 1),
                          boxShadow: [
                            BoxShadow(
                                color: theme.accent
                                    .withOpacity(isSelected ? .18 : .07),
                                blurRadius: isSelected ? 22 : 12)
                          ],
                        ),
                        child: Column(children: [
                          Expanded(
                              child: ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      _ThemePreview(
                                          theme: theme, variant: index),
                                      if (isSelected)
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: Icon(
                                            Icons.check_circle,
                                            color: theme.accentSoft,
                                            semanticLabel: 'Active theme',
                                          ),
                                        ),
                                    ],
                                  ))),
                          const SizedBox(height: 9),
                          Text(theme.name,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13)),
                          const SizedBox(height: 3),
                          Text(theme.description,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 10, color: Colors.white60)),
                        ]),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ]),
      );
}

class _ThemePreview extends StatelessWidget {
  const _ThemePreview({required this.theme, required this.variant});
  final MandyPalette theme;
  final int variant;

  @override
  Widget build(BuildContext context) => SizedBox.expand(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
                center: const Alignment(-.2, -.3),
                radius: 1.2,
                colors: [
                  theme.accent.withOpacity(.28),
                  theme.panel,
                  theme.background
                ]),
          ),
          child: CustomPaint(painter: _ThemeArtworkPainter(theme, variant)),
        ),
      );
}

class _ThemeArtworkPainter extends CustomPainter {
  const _ThemeArtworkPainter(this.theme, this.variant);
  final MandyPalette theme;
  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final accent = Paint()
      ..color = theme.accent.withOpacity(.58)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final soft = Paint()
      ..color = theme.accentSoft.withOpacity(.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8;
    if (variant == 1) {
      for (var i = 0; i < 10; i++) {
        final x = size.width * ((i * .173 + .12) % 1);
        final y = size.height * ((i * .331 + .14) % .85);
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(i * .56);
        final petalPaint = Paint()
          ..color = theme.accentSoft.withOpacity(.45 + (i % 3) * .1);
        for (var petal = 0; petal < 5; petal++) {
          canvas.save();
          canvas.rotate(petal * math.pi * 2 / 5);
          canvas.drawOval(
              Rect.fromCenter(center: Offset(0, -5), width: 4, height: 8),
              petalPaint);
          canvas.restore();
        }
        canvas.drawCircle(
            Offset.zero, 1.5, Paint()..color = Colors.white.withOpacity(.7));
        canvas.restore();
      }
    } else if (variant == 2 || variant == 3) {
      for (var i = 0; i < 5; i++) {
        final path = Path()
          ..moveTo(-8, size.height * (.48 + i * .12))
          ..cubicTo(
              size.width * .28,
              size.height * (.12 + i * .11),
              size.width * .62,
              size.height * (.86 - i * .1),
              size.width + 8,
              size.height * (.32 + i * .12));
        canvas.drawPath(path, i.isEven ? accent : soft);
      }
    } else {
      final horizon = Path()
        ..moveTo(0, size.height * .72)
        ..cubicTo(size.width * .25, size.height * .35, size.width * .55,
            size.height * .9, size.width, size.height * .44);
      canvas.drawPath(horizon, accent);
      for (var i = 0; i < 3; i++) {
        final x = size.width * (.22 + i * .27);
        final y = size.height * (.28 + (i % 2) * .15);
        final heart = Path()
          ..moveTo(x, y + 4)
          ..cubicTo(x - 8, y - 2, x - 5, y - 8, x, y - 3)
          ..cubicTo(x + 5, y - 8, x + 8, y - 2, x, y + 4);
        canvas.drawPath(
            heart, Paint()..color = theme.accentSoft.withOpacity(.78));
      }
    }
    for (var i = 0; i < 8; i++) {
      final x = size.width * ((i * .241 + .1) % 1);
      final y = size.height * ((i * .381 + .12) % 1);
      final r = i.isEven ? 1.5 : 1.0;
      canvas.drawCircle(
          Offset(x, y), r, Paint()..color = theme.accentSoft.withOpacity(.38));
    }
  }

  @override
  bool shouldRepaint(covariant _ThemeArtworkPainter oldDelegate) =>
      oldDelegate.theme != theme || oldDelegate.variant != variant;
}

class _SettingRow extends StatelessWidget {
  const _SettingRow(
      {required this.icon,
      required this.title,
      required this.detail,
      required this.onTap});
  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: MandyPanel(
          padding: EdgeInsets.zero,
          child: ListTile(
              leading: Icon(icon, color: pink),
              title: Text(title,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(detail,
                  style: const TextStyle(fontSize: 11, color: Colors.white60)),
              trailing: Icon(Icons.chevron_right_rounded, color: softPink),
              onTap: onTap)));
}
