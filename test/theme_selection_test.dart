import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mandy_ai/screens/settings_screen.dart';
import 'package:mandy_ai/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('theme selection applies across routes and survives reload',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    activeMandyPalette.value = mandyPalettes.first;
    addTearDown(() => activeMandyPalette.value = mandyPalettes.first);

    await tester.pumpWidget(ValueListenableBuilder<MandyPalette>(
      valueListenable: activeMandyPalette,
      builder: (_, __, ___) => MaterialApp(
        theme: buildMandyTheme(),
        home: Scaffold(
          body: Builder(builder: (context) {
            return TextButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(builder: (_) => const ThemeChooserScreen()),
              ),
              child: const Text('Choose theme'),
            );
          }),
        ),
      ),
    ));

    await tester.tap(find.text('Choose theme'));
    await tester.pumpAndSettle();
    for (final palette in mandyPalettes.skip(1)) {
      await tester.ensureVisible(find.text(palette.name));
      await tester.tap(find.text(palette.name));
      await tester.pumpAndSettle();
      expect(activeMandyPalette.value, palette);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Icon && widget.semanticLabel == 'Active theme',
        ),
        findsOneWidget,
      );
      expect(tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
          palette.background);
    }

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Choose theme'))).colorScheme.primary,
      mandyPalettes.last.accent,
    );
    await tester.runAsync(() async {
      activeMandyPalette.value = mandyPalettes.first;
      await MandyThemeController.load();
    });
    await tester.pumpAndSettle();
    expect(activeMandyPalette.value, mandyPalettes.last);
  });
}
