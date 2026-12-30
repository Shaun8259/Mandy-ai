import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

class VoiceAccessException implements Exception {
  const VoiceAccessException(this.message, {this.openSettings = false});

  final String message;
  final bool openSettings;
}

class VoiceService {
  VoiceService._();
  static final instance = VoiceService._();

  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  Future<void>? _voiceSetup;
  bool _starting = false;
  ValueChanged<bool>? _onListening;
  ValueChanged<String>? _onError;

  Future<void> _request(Permission permission, String label) async {
    final current = await permission.status;
    final status = current.isDenied ? await permission.request() : current;
    if (status.isGranted) return;
    throw VoiceAccessException(
      status.isRestricted
          ? '$label access is restricted on this device.'
          : 'Allow $label access to use voice input.',
      openSettings: !status.isRestricted,
    );
  }

  Future<void> listen({
    required ValueChanged<String> onWords,
    required ValueChanged<bool> onListening,
    required ValueChanged<String> onError,
    required bool Function() isActive,
  }) async {
    if (_starting || _speech.isListening) return;
    _starting = true;
    try {
      await _request(Permission.microphone, 'microphone');
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _request(Permission.speech, 'speech recognition');
      }
      if (!isActive()) return;
      final ready = await _speech.initialize(
        options: [SpeechToText.androidNoBluetooth],
        onStatus: (status) {
          if (status == SpeechToText.doneStatus) {
            final callback = _onListening;
            _onListening = null;
            _onError = null;
            callback?.call(false);
          }
        },
        onError: (_) {
          final callback = _onError;
          _onListening = null;
          _onError = null;
          callback?.call('Speech recognition stopped. Try speaking again.');
        },
      );
      if (!isActive()) return;
      if (!ready) {
        throw const VoiceAccessException(
          'Speech recognition is unavailable on this device.',
        );
      }

      _onListening = onListening;
      _onError = onError;
      onListening(true);
      await _speech.listen(
        listenFor: const Duration(seconds: 35),
        onResult: (result) => onWords(result.recognizedWords),
      );
    } catch (_) {
      _onListening = null;
      _onError = null;
      rethrow;
    } finally {
      _starting = false;
    }
  }

  Future<void> stopListening() async => _speech.stop();

  Future<void> speak(String text, {String language = 'en-IN'}) async {
    await (_voiceSetup ??= _configureVoice());
    await _tts.setLanguage(language);
    await _tts.speak(text);
  }

  Future<void> _configureVoice() async {
    await _tts.setSpeechRate(.46);
    await _tts.setPitch(1.08);
    try {
      final voices = await _tts.getVoices;
      if (voices is! List) return;
      for (final voice in voices.whereType<Map>()) {
        final name = (voice['name'] ?? '').toString().toLowerCase();
        final gender = (voice['gender'] ?? '').toString().toLowerCase();
        final locale = (voice['locale'] ?? '').toString().toLowerCase();
        final preferred = gender == 'female' ||
            name.contains('female') ||
            name.contains('samantha') ||
            name.contains('zira');
        if (preferred && (locale.startsWith('en') || locale.isEmpty)) {
          await _tts.setVoice({
            'name': voice['name'].toString(),
            'locale': (voice['locale'] ?? 'en-IN').toString(),
          });
          break;
        }
      }
    } catch (_) {
      // Keep the device's default voice if voice enumeration is unavailable.
    }
  }

  Future<void> stopSpeaking() async => _tts.stop();
}
