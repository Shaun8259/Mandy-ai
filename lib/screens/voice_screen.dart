import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/voice_service.dart';
import '../theme.dart';
import '../widgets/glow_avatar.dart';
import '../widgets/mandy_ui.dart';

class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key});
  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> {
  final voice = VoiceService.instance;
  final api = ApiService();
  final entry = TextEditingController();
  bool listening = false,
      thinking = false,
      speaking = false,
      keyboardMode = false;
  String lastReply = '';
  String transcript = 'Tap the microphone and talk with MANDY.';
  String? error;

  Future<void> toggle() async {
    if (listening) {
      await voice.stopListening();
      return;
    }
    try {
      await voice.listen(
        isActive: () => mounted,
        onWords: (words) {
          if (!mounted) return;
          entry.text = words;
          setState(() => transcript = words);
        },
        onListening: (active) {
          if (!mounted) return;
          setState(() {
            listening = active;
            if (active) {
              error = null;
              transcript = 'I’m listening…';
            }
          });
          if (!active &&
              transcript.trim().isNotEmpty &&
              transcript != 'I’m listening…') {
            askMandy();
          }
        },
        onError: (message) {
          if (!mounted) return;
          setState(() {
            listening = false;
            error = message;
          });
        },
      );
    } catch (failure) {
      if (!mounted) return;
      setState(() => listening = false);
      showVoiceAccessError(context, failure);
    }
  }

  Future<void> askMandy() async {
    final q = keyboardMode ? entry.text.trim() : transcript.trim();
    if (q.isEmpty ||
        q == 'I’m listening…' ||
        q == 'Tap the microphone and talk with MANDY.' ||
        thinking) return;
    setState(() {
      thinking = true;
      error = null;
    });
    try {
      final answer = await api.sendMessage(message: q);
      if (!mounted) return;
      setState(() {
        transcript = answer;
        lastReply = answer;
        entry.clear();
        thinking = false;
        speaking = true;
      });
      await voice.speak(answer);
      if (mounted) setState(() => speaking = false);
    } catch (_) {
      if (mounted)
        setState(() {
          thinking = false;
          speaking = false;
          error =
              'Could not get an AI response. Check your connection and try again.';
        });
    }
  }

  Future<void> toggleSpeaker() async {
    if (speaking) {
      await voice.stopSpeaking();
      if (mounted) setState(() => speaking = false);
      return;
    }
    if (lastReply.isEmpty) return;
    setState(() => speaking = true);
    await voice.speak(lastReply);
    if (mounted) setState(() => speaking = false);
  }

  @override
  void dispose() {
    entry.dispose();
    voice.stopListening();
    voice.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
        child: Column(children: [
          const SizedBox(height: 12),
          Icon(Icons.favorite,
              color: Theme.of(context).colorScheme.primary, size: 26),
          const SizedBox(height: 8),
          RichText(
              text: TextSpan(
                  style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1),
                  children: [
                const TextSpan(text: 'MANDY '),
                TextSpan(text: 'AI', style: TextStyle(color: pink))
              ])),
          const Text('Voice Mode', style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 28),
          Stack(alignment: Alignment.center, children: [
            Container(
                width: 278,
                height: 278,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                        colors: [pink.withOpacity(.22), pink.withOpacity(0)]))),
            Container(
                width: 224,
                height: 224,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: pink.withOpacity(.5)),
                    boxShadow: [
                      BoxShadow(color: pink.withOpacity(.19), blurRadius: 30)
                    ]),
                child: GlowAvatar(
                    size: 212, listening: listening, speaking: speaking)),
            Positioned(
                bottom: 5,
                child: MandyWaveform(
                    active: listening || speaking, height: 37, count: 27)),
          ]),
          const SizedBox(height: 18),
          Text(
              listening
                  ? 'I’m listening…'
                  : thinking
                      ? 'Thinking…'
                      : speaking
                          ? 'MANDY is speaking…'
                          : 'Ready when you are',
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 9),
          MandyWaveform(active: listening || speaking, height: 32, count: 19),
          const SizedBox(height: 12),
          if (keyboardMode)
            TextField(
                controller: entry,
                minLines: 1,
                maxLines: 4,
                onChanged: (value) => setState(() => transcript = value),
                decoration: const InputDecoration(hintText: 'Type a message…'))
          else
            MandyPanel(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Text(transcript,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: softPink, fontSize: 12))),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(error!,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(color: Colors.orangeAccent, fontSize: 12))
          ],
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _RoundControl(
                icon: keyboardMode
                    ? Icons.keyboard_hide_rounded
                    : Icons.keyboard_alt_outlined,
                label: 'Type',
                onTap: () => setState(() => keyboardMode = !keyboardMode)),
            GestureDetector(
                onTap: thinking
                    ? null
                    : (listening ? toggle : (keyboardMode ? askMandy : toggle)),
                child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: pink,
                        border: Border.all(
                            color: softPink.withOpacity(.8), width: 2),
                        boxShadow: [
                          BoxShadow(
                              color: pink.withOpacity(.45),
                              blurRadius: 26,
                              spreadRadius: 2)
                        ]),
                    child: Icon(
                        listening
                            ? Icons.stop_rounded
                            : (keyboardMode
                                ? Icons.send_rounded
                                : Icons.mic_rounded),
                        color: Colors.white,
                        size: 34))),
            _RoundControl(
                icon: speaking
                    ? Icons.volume_off_rounded
                    : Icons.volume_up_outlined,
                label: speaking ? 'Stop' : 'Speaker',
                onTap: toggleSpeaker),
          ]),
          const SizedBox(height: 9),
          Text(
              keyboardMode
                  ? 'Type a message, then tap send.'
                  : 'Tap the microphone to start or stop speaking.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ]),
      );
}

class _RoundControl extends StatelessWidget {
  const _RoundControl(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Column(children: [
        InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(30),
            child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: panel2,
                    border: Border.all(color: pink.withOpacity(.55))),
                child: Icon(icon, color: softPink, size: 21))),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 9))
      ]);
}
