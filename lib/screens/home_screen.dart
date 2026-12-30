import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/glow_avatar.dart';
import '../widgets/mandy_ui.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onQuickQuestion,
    required this.onOpenRecentChats,
    required this.onOpenVoice,
    required this.name,
  });

  final ValueChanged<String> onQuickQuestion;
  final VoidCallback onOpenRecentChats;
  final VoidCallback onOpenVoice;
  final String name;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _composer = TextEditingController();

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _composer.text.trim();
    if (text.isEmpty) return;
    _composer.clear();
    widget.onQuickQuestion(text);
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
        children: [
          Row(
            children: [
              Tooltip(
                message: 'Recent chats',
                child: MandyIconButton(
                  icon: Icons.menu_rounded,
                  onTap: widget.onOpenRecentChats,
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Icon(Icons.favorite,
                        color: Theme.of(context).colorScheme.primary, size: 17),
                    const SizedBox(height: 2),
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2),
                        children: [
                          TextSpan(
                              text: 'MANDY ',
                              style: TextStyle(color: Colors.white)),
                          TextSpan(text: 'AI', style: TextStyle(color: pink)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              MandyIconButton(
                icon: Icons.notifications_none_rounded,
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('You’re all caught up 💗')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Center(
            child: Text('Your Voice. Your Companion. Your MANDY.',
                style: TextStyle(color: Colors.white70, fontSize: 11)),
          ),
          const SizedBox(height: 13),
          SizedBox(
            height: 188,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                        colors: [pink.withOpacity(.18), pink.withOpacity(0)]),
                  ),
                ),
                GlowAvatar(size: 168),
                Positioned(
                    left: 42,
                    top: 28,
                    child: Icon(Icons.favorite,
                        color: pink.withOpacity(.85), size: 18)),
                Positioned(
                    right: 37,
                    top: 50,
                    child: Icon(Icons.auto_awesome,
                        color: softPink.withOpacity(.92), size: 19)),
                Positioned(
                    right: 62,
                    bottom: 19,
                    child: Icon(Icons.local_florist,
                        color: pink.withOpacity(.72), size: 18)),
              ],
            ),
          ),
          MandyPanel(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            glow: true,
            child: Column(
              children: [
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                        fontSize: 21, fontWeight: FontWeight.w800),
                    children: [
                      const TextSpan(text: "Hey! I'm "),
                      TextSpan(text: 'MANDY', style: TextStyle(color: pink)),
                      const TextSpan(text: ' 💗'),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Text('How are you today, ${widget.name}?',
                    style: TextStyle(color: softPink, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 15),
          const Center(
              child: Text('What would you like to do?',
                  style: TextStyle(fontWeight: FontWeight.w600))),
          const SizedBox(height: 9),
          _Suggestion(
            icon: Icons.favorite_rounded,
            title: 'Do you have a boyfriend?',
            question: 'MANDY, do you have a boyfriend?',
            onTap: widget.onQuickQuestion,
          ),
          _Suggestion(
            icon: Icons.favorite_border_rounded,
            title: 'What makes our relationship special?',
            question: 'What makes our relationship special?',
            onTap: widget.onQuickQuestion,
          ),
          _Suggestion(
            icon: Icons.event_available_rounded,
            title: 'Plan a cute date for us',
            question: 'Can you plan a cute, thoughtful date for us?',
            onTap: widget.onQuickQuestion,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _composer,
                  minLines: 1,
                  maxLines: 2,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: 'Ask MANDY anything…',
                    prefixIcon: Icon(Icons.auto_awesome, color: pink, size: 19),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 13),
                    filled: true,
                    fillColor: panel2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: widget.onOpenVoice,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: pink,
                    boxShadow: [
                      BoxShadow(color: pink.withOpacity(.35), blurRadius: 18)
                    ],
                  ),
                  child:
                      const Icon(Icons.mic_none_rounded, color: Colors.white),
                ),
              ),
              const SizedBox(width: 7),
              GestureDetector(
                onTap: _submit,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: pink.withOpacity(.6)),
                    color: panel,
                  ),
                  child: Icon(Icons.arrow_upward_rounded, color: softPink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          const Center(
            child: Text('Ask anything in English, Tamil or Tanglish.',
                style: TextStyle(color: Colors.white54, fontSize: 10)),
          ),
        ],
      );
}

class _Suggestion extends StatelessWidget {
  const _Suggestion(
      {required this.icon,
      required this.title,
      required this.question,
      required this.onTap});

  final IconData icon;
  final String title;
  final String question;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(17),
            onTap: () => onTap(question),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17),
                gradient: LinearGradient(
                    colors: [panel2.withOpacity(.96), panel.withOpacity(.96)]),
                border: Border.all(color: pink.withOpacity(.32)),
              ),
              child: Row(
                children: [
                  Icon(icon, color: pink, size: 19),
                  const SizedBox(width: 11),
                  Expanded(
                      child: Text(title,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600))),
                  Icon(Icons.chevron_right_rounded,
                      color: softPink.withOpacity(.85), size: 20),
                ],
              ),
            ),
          ),
        ),
      );
}
