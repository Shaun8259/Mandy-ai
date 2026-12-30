import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'theme.dart';
import 'widgets/petal_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MandyThemeController.load();
  runApp(const MandyPortfolioApp());
}

class MandyPortfolioApp extends StatelessWidget {
  const MandyPortfolioApp({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<MandyPalette>(
        valueListenable: activeMandyPalette,
        builder: (context, palette, child) => MaterialApp(
          title: 'MANDY AI',
          debugShowCheckedModeBanner: false,
          theme: buildMandyTheme(),
          home: const _PreviewHome(),
        ),
      );
}

class _PreviewHome extends StatefulWidget {
  const _PreviewHome();

  @override
  State<_PreviewHome> createState() => _PreviewHomeState();
}

class _PreviewHomeState extends State<_PreviewHome> {
  final _examples = <String, String>{
    'MANDY, do you have a boyfriend?':
        'I’m an AI companion. My character has a fictional relationship story, and you can explore the app without sharing any personal details.',
    'What makes our relationship special?':
        'Make space for the small things, like asking about each other’s day and noticing what makes the other person feel understood.',
    'Can you plan a cute, thoughtful date for us?':
        'Try a sunset walk with your favourite takeaway, then each pick one song to share.',
  };
  final _recent = <String>[];

  void _openExample(String question) {
    if (!_recent.contains(question))
      setState(() => _recent.insert(0, question));
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(question),
        content: Text(
          _examples[question] ??
              'This preview runs locally. Try one of the suggested questions to see a sample conversation.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showRecent() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            const ListTile(title: Text('Recent examples')),
            if (_recent.isEmpty)
              const ListTile(subtitle: Text('Try a question to start.')),
            for (final question in _recent)
              ListTile(
                title: Text(question),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _openExample(question);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showVoiceInfo() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Voice chat is available in the connected build.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Portfolio preview'),
          actions: [
            IconButton(
              tooltip: 'Choose a theme',
              icon: const Icon(Icons.palette_outlined),
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => const ThemeChooserScreen()),
              ),
            ),
          ],
        ),
        body: PetalBackground(
          child: SafeArea(
            top: false,
            child: HomeScreen(
              name: 'there',
              onQuickQuestion: _openExample,
              onOpenRecentChats: _showRecent,
              onOpenVoice: _showVoiceInfo,
            ),
          ),
        ),
      );
}
