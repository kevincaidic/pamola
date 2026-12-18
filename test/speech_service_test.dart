import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paloma/data/plant_catalog.dart';
import 'package:paloma/models/plant.dart';
import 'package:paloma/models/speech_language.dart';
import 'package:paloma/services/local_store.dart';
import 'package:paloma/services/speech_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_tts');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory directory;
  late LocalStore store;
  late SpeechService speech;
  late List<Map<String, String>> deviceVoices;
  late List<String> spoken;
  late List<MethodCall> calls;
  Completer<int>? pendingSpeech;
  Completer<void>? speechStarted;
  var voiceResult = 1;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('pamola-speech-');
    store = LocalStore(await SharedPreferences.getInstance(), directory);
    deviceVoices = [
      {'name': 'english', 'locale': 'en-US', 'network_required': '0'},
      {'name': 'tagalog', 'locale': 'fil-PH', 'network_required': '0'},
      {'name': 'cebuano', 'locale': 'ceb-PH', 'network_required': '0'},
    ];
    spoken = [];
    calls = [];
    pendingSpeech = null;
    speechStarted = null;
    voiceResult = 1;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'getVoices') return deviceVoices;
      if (call.method == 'setVoice') return voiceResult;
      if (call.method == 'speak') {
        final args = call.arguments;
        spoken.add(args is Map ? args['text'] as String : args as String);
        speechStarted?.complete();
        if (pendingSpeech != null) return pendingSpeech!.future;
      }
      return 1;
    });
    speech = SpeechService(store);
  });

  tearDown(() async {
    await speech.stop();
    speech.dispose();
    await Future<void>.delayed(Duration.zero);
    messenger.setMockMethodCallHandler(channel, null);
    await directory.delete(recursive: true);
  });

  test(
    'Recognizes Filipino/Tagalog locale aliases without treating them as Cebuano',
    () async {
      deviceVoices = [
        {'name': 'filipino', 'locale': 'fil-PH'},
        {'name': 'tagalog', 'locale': 'tl_PH'},
        {'name': 'tagalog-iso', 'locale': 'tgl-PH'},
        {'name': 'cebuano', 'locale': 'ceb-PH'},
        {'name': 'other-bisayan', 'locale': 'bis-PH'},
        {'name': 'network', 'locale': 'fil-PH', 'network_required': 'true'},
        {'name': 'network-number', 'locale': 'en-US', 'network_required': '1'},
        {
          'name': 'not-downloaded',
          'locale': 'en-US',
          'features': 'notInstalled',
        },
      ];
      await speech.initialize();
      expect(speech.voicesFor(SpeechLanguage.tagalog), hasLength(3));
      expect(
        speech.voicesFor(SpeechLanguage.cebuano).single['name'],
        'cebuano',
      );
      expect(speech.voicesFor(SpeechLanguage.english), isEmpty);
      await speech.selectLanguage(SpeechLanguage.tagalog);
      expect(speech.error, isNull);
    },
  );

  for (final language in SpeechLanguage.values) {
    test(
      'Speaks translated ${language.label} steps in order with the matching voice',
      () async {
        await speech.selectLanguage(language);
        await speech.play(PlantCatalog.steps);
        expect(speech.error, isNull);
        expect(
          spoken,
          PlantCatalog.steps
              .map((step) => step.narrationFor(language.code))
              .toList(),
        );
        final locale =
            calls.lastWhere((call) => call.method == 'setLanguage').arguments
                as String;
        expect(language.matchesLocale(locale), isTrue);
        expect(speech.activeStep, isNull);
        expect(store.speechLanguage, language.code);
      },
    );
  }

  test(
    'Unavailable Cebuano never speaks through an English or Tagalog voice',
    () async {
      deviceVoices.removeWhere((voice) => voice['locale'] == 'ceb-PH');
      await speech.selectLanguage(SpeechLanguage.cebuano);
      await speech.play(PlantCatalog.steps);
      expect(speech.language, SpeechLanguage.cebuano);
      expect(speech.error, contains('No offline Cebuano voice'));
      expect(spoken, isEmpty);
      expect(calls.where((call) => call.method == 'setLanguage'), isEmpty);
      expect(
        PlantCatalog.steps.first.textFor('ceb')?.title,
        'Siguroha ang pagkaila sa tanom',
      );
    },
  );

  test(
    'Refresh detects a newly installed voice and recovers playback',
    () async {
      deviceVoices.removeWhere((voice) => voice['locale'] == 'fil-PH');
      await speech.selectLanguage(SpeechLanguage.tagalog);
      expect(speech.error, isNotNull);
      deviceVoices.add({
        'name': 'new-tagalog',
        'locale': 'tl-PH',
        'network_required': '0',
      });
      await speech.refreshVoices();
      await speech.play([PlantCatalog.steps.first]);
      expect(speech.error, isNull);
      expect(spoken.single, startsWith('Hakbang 1.'));
    },
  );

  test('Language and selected voice survive a new service instance', () async {
    deviceVoices.add({
      'name': 'second-tagalog',
      'locale': 'fil-PH',
      'network_required': '0',
    });
    await speech.selectLanguage(SpeechLanguage.tagalog);
    await speech.selectVoice(speech.availableVoices.last);
    await speech.stop();
    speech.dispose();
    speech = SpeechService(store);
    await speech.initialize();
    expect(speech.language, SpeechLanguage.tagalog);
    expect(speech.selectedVoice?['name'], 'second-tagalog');
    expect(store.voiceLocale, 'fil-PH');
  });

  test(
    'Missing translations and rejected voices never produce wrong-language audio',
    () async {
      await speech.selectLanguage(SpeechLanguage.tagalog);
      await speech.play([
        PlantCatalog.steps.first,
        const PreparationStep(2, 'New', 'English only'),
      ]);
      expect(spoken, isEmpty);
      expect(speech.error, contains('no Tagalog translation'));
      voiceResult = 0;
      await speech.play(PlantCatalog.steps);
      expect(spoken, isEmpty);
      expect(speech.error, contains('could not be loaded'));
    },
  );

  test(
    'Changing language stops the old sequence before another step can play',
    () async {
      pendingSpeech = Completer<int>();
      speechStarted = Completer<void>();
      final playback = speech.play(PlantCatalog.steps);
      await speechStarted!.future;
      await speech.selectLanguage(SpeechLanguage.tagalog);
      pendingSpeech!.complete(1);
      await playback;
      expect(spoken, hasLength(1));
      expect(spoken.single, startsWith('Step 1.'));
      expect(speech.language, SpeechLanguage.tagalog);
      expect(speech.activeStep, isNull);
    },
  );
}
