import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MandyPalette {
  const MandyPalette({
    required this.id,
    required this.name,
    required this.background,
    required this.panel,
    required this.panelAlt,
    required this.accent,
    required this.accentSoft,
    required this.description,
  });

  final String id;
  final String name;
  final Color background;
  final Color panel;
  final Color panelAlt;
  final Color accent;
  final Color accentSoft;
  final String description;
}

const mandyPalettes = <MandyPalette>[
  MandyPalette(
    id: 'romantic_pink',
    name: 'Romantic Pink',
    background: Color(0xFF0A0509),
    panel: Color(0xFF1A0D15),
    panelAlt: Color(0xFF28131E),
    accent: Color(0xFFFF4FA3),
    accentSoft: Color(0xFFFFC0DB),
    description: 'Roses, hearts and a rosy glow',
  ),
  MandyPalette(
    id: 'sakura_dream',
    name: 'Sakura Dream',
    background: Color(0xFF100810),
    panel: Color(0xFF24111F),
    panelAlt: Color(0xFF35162A),
    accent: Color(0xFFFF83B7),
    accentSoft: Color(0xFFFFD4E7),
    description: 'Soft blossom pinks',
  ),
  MandyPalette(
    id: 'luxury_dark',
    name: 'Luxury Dark',
    background: Color(0xFF08070D),
    panel: Color(0xFF17141E),
    panelAlt: Color(0xFF25202D),
    accent: Color(0xFFC486FF),
    accentSoft: Color(0xFFE2CEFF),
    description: 'Deep plum with violet light',
  ),
  MandyPalette(
    id: 'minimal_rose',
    name: 'Minimal Rose',
    background: Color(0xFF16090F),
    panel: Color(0xFF29131C),
    panelAlt: Color(0xFF3A1B28),
    accent: Color(0xFFFF739D),
    accentSoft: Color(0xFFFFD6E1),
    description: 'Clean rose with gentle contrast',
  ),
];

final ValueNotifier<MandyPalette> activeMandyPalette =
    ValueNotifier(mandyPalettes.first);

class MandyThemeController {
  static const _storageKey = 'mandy_theme_palette';

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString(_storageKey);
      activeMandyPalette.value = mandyPalettes.firstWhere(
        (palette) => palette.id == id,
        orElse: () => mandyPalettes.first,
      );
    } catch (_) {
      // Keep the default if device preferences are unavailable.
    }
  }

  static Future<void> select(MandyPalette palette) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_storageKey, palette.id)) {
      throw StateError('Could not save the theme.');
    }
    activeMandyPalette.value = palette;
  }
}

MandyPalette get mandyPalette => activeMandyPalette.value;
Color get ink => mandyPalette.background;
Color get panel => mandyPalette.panel;
Color get panel2 => mandyPalette.panelAlt;
Color get pink => mandyPalette.accent;
Color get hotPink => mandyPalette.accent;
Color get softPink => mandyPalette.accentSoft;

ThemeData buildMandyTheme() => ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ink,
      colorScheme: ColorScheme.dark(
        primary: pink,
        secondary: softPink,
        surface: panel,
      ),
      useMaterial3: true,
      fontFamily: 'Roboto',
      appBarTheme:
          AppBarTheme(backgroundColor: ink, foregroundColor: Colors.white),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: panel2,
        hintStyle: const TextStyle(color: Color(0xFFBDAEB7)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: Color(0xFF553047)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: Color(0xFF553047)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: pink, width: 1.4),
        ),
      ),
    );
