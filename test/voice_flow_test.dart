import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mandy_ai/services/voice_service.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  const speech = MethodChannel('plugin.csdcorp.com/speech_to_text');
  const tts = MethodChannel('flutter_tts');

  Future<void> speechEvent(String method, Object argument) =>
      messenger.handlePlatformMessage(
        speech.name,
        speech.codec.encodeMethodCall(MethodCall(method, argument)),
        (_) {},
      );

  test('voice requests the relevant permissions and uses native speech and TTS',
      () async {
    final requested = <int>[];
    final recognizerCalls = <String>[];
    final spoken = <Object?>[];
    var micStatus = PermissionStatus.denied;
    var micGrant = PermissionStatus.granted;
    messenger.setMockMethodCallHandler(permissions, (call) async {
      if (call.method == 'checkPermissionStatus') {
        return call.arguments == Permission.microphone.value
            ? micStatus.index
            : PermissionStatus.denied.index;
      }
      final permission = (call.arguments as List).single as int;
      requested.add(permission);
      return {
        permission: permission == Permission.microphone.value
            ? micGrant.index
            : PermissionStatus.granted.index,
      };
    });
    messenger.setMockMethodCallHandler(speech, (call) async {
      recognizerCalls.add(call.method);
      return true;
    });
    messenger.setMockMethodCallHandler(tts, (call) async {
      if (call.method == 'getVoices') return <Object>[];
      if (call.method == 'speak') spoken.add(call.arguments);
      return 1;
    });
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      for (final channel in [permissions, speech, tts]) {
        messenger.setMockMethodCallHandler(channel, null);
      }
    });

    final service = VoiceService.instance;
    final words = <String>[];
    final listening = <bool>[];
    Future<void> start() => service.listen(
          isActive: () => true,
          onWords: words.add,
          onListening: listening.add,
          onError: fail,
        );

    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    micGrant = PermissionStatus.permanentlyDenied;
    await expectLater(
      start(),
      throwsA(isA<VoiceAccessException>().having(
        (error) => error.openSettings,
        'offers system settings',
        true,
      )),
    );
    expect(recognizerCalls, isEmpty);

    micGrant = PermissionStatus.granted;
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      debugDefaultTargetPlatformOverride = platform;
      requested.clear();
      listening.clear();
      words.clear();
      await start();
      expect(requested, [
        Permission.microphone.value,
        if (platform == TargetPlatform.iOS) Permission.speech.value,
      ]);
      await speechEvent('notifyStatus', 'listening');
      await speechEvent(
          'textRecognition',
          jsonEncode({
            'alternates': [
              {'recognizedWords': 'Hello MANDY', 'confidence': 1.0}
            ],
            'resultType': 1,
          }));
      await speechEvent('notifyStatus', 'done');
      expect(words, ['Hello MANDY']);
      expect(listening, [true, false]);
    }
    expect(recognizerCalls.where((call) => call == 'listen'), hasLength(2));

    micStatus = PermissionStatus.granted;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    requested.clear();
    await start();
    expect(requested, isEmpty);
    await speechEvent('notifyStatus', 'done');
    await service.speak('Hello from MANDY');
    expect(spoken, ['Hello from MANDY']);
  });
}
