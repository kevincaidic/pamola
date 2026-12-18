import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/plant.dart';
import '../models/speech_language.dart';
import 'local_store.dart';

class SpeechService extends ChangeNotifier {
  SpeechService(this.store, {FlutterTts? engine})
    : engine = engine ?? FlutterTts();
  final LocalStore store;
  final FlutterTts engine;
  int? activeStep;
  int? _pendingStep;
  int _generation = 0;
  List<Map<String, String>> voices = [];
  String? error;
  bool _ready = false;
  SpeechLanguage get language => SpeechLanguage.fromCode(store.speechLanguage);
  List<Map<String, String>> voicesFor(SpeechLanguage language) => voices
      .where((voice) => language.matchesLocale(voice['locale']!))
      .toList();
  List<Map<String, String>> get availableVoices => voicesFor(language);
  Map<String, String>? get selectedVoice {
    final available = availableVoices;
    return available
            .where(
              (voice) =>
                  voice['name'] == store.voiceName &&
                  (store.voiceLocale == null ||
                      voice['locale'] == store.voiceLocale),
            )
            .firstOrNull ??
        available.firstOrNull;
  }

  String unavailableMessage(SpeechLanguage language) =>
      'No offline ${language.label} voice is available on this device. '
      'Install a TTS voice that supports ${language.label} in device settings, '
      'then refresh the voice list. The translated sample guide can still be read.';

  Future<void> _loadVoices() async {
    final raw = await engine.getVoices as List? ?? [];
    voices = raw
        .whereType<Map>()
        .where((voice) {
          final locale = '${voice['locale']}';
          final network = '${voice['network_required']}'.toLowerCase();
          final features = '${voice['features']}'.toLowerCase();
          return voice['name'] is String &&
              voice['locale'] is String &&
              SpeechLanguage.values.any(
                (language) => language.matchesLocale(locale),
              ) &&
              network != 'true' &&
              network != '1' &&
              !features.contains('notinstalled');
        })
        .map(
          (voice) => {
            'name': '${voice['name']}',
            'locale': '${voice['locale']}',
          },
        )
        .toList();
  }

  Future<void> _configureVoice() async {
    final voice = selectedVoice;
    if (voice == null) throw StateError(unavailableMessage(language));
    if (await engine.setLanguage(voice['locale']!) != 1 ||
        await engine.setVoice(voice) != 1) {
      throw StateError(
        'The selected ${language.label} voice could not be loaded. '
        'Refresh the voice list or check your device speech settings.',
      );
    }
  }

  Future<void> refreshVoices() async {
    await initialize();
    if (!_ready) {
      _initialization = null;
      await initialize();
    }
    if (!_ready) return;
    try {
      await _loadVoices();
      error = selectedVoice == null ? unavailableMessage(language) : null;
    } catch (_) {
      error = 'Unable to refresh voices. Check your device speech settings.';
    }
    notifyListeners();
  }

  Future<void>? _initialization;
  Future<void> initialize() => _initialization ??= _initialize();
  Future<void> _initialize() async {
    try {
      await engine.awaitSpeakCompletion(true);
      if (Platform.isIOS) await engine.setSharedInstance(true);
      engine.setStartHandler(() {
        activeStep = _pendingStep;
        notifyListeners();
      });
      engine.setErrorHandler((message) {
        error = 'Speech playback failed. Check the installed voice and replay.';
        _generation++;
        activeStep = null;
        _pendingStep = null;
        notifyListeners();
      });
      await _loadVoices();
      _ready = true;
      error = selectedVoice == null ? unavailableMessage(language) : null;
    } catch (e) {
      error = e is StateError
          ? e.message.toString()
          : 'Device speech is unavailable. Enable a TTS engine in device settings.';
    }
    notifyListeners();
  }

  Future<void> selectVoice(Map<String, String> voice) async {
    await initialize();
    await stop();
    if (!availableVoices.any(
      (item) =>
          item['name'] == voice['name'] && item['locale'] == voice['locale'],
    )) {
      error = 'Choose an available ${language.label} voice.';
    } else {
      await store.setVoice(voice['name']!, locale: voice['locale']);
      try {
        await _configureVoice();
        error = null;
      } catch (e) {
        error = e is StateError
            ? e.message.toString()
            : 'Unable to select this voice.';
      }
    }
    notifyListeners();
  }

  Future<void> selectLanguage(SpeechLanguage language) async {
    await initialize();
    await stop();
    await store.setSpeechLanguage(language.code);
    try {
      await _configureVoice();
      error = null;
    } catch (e) {
      error = e is StateError
          ? e.message.toString()
          : 'Unable to load this language.';
    }
    notifyListeners();
  }

  Future<void> play(List<PreparationStep> steps) async {
    await initialize();
    await stop();
    if (!_ready) {
      notifyListeners();
      return;
    }
    final token = _generation;
    error = null;
    try {
      await _configureVoice();
      if (token != _generation) return;
      if (steps.any((step) => step.narrationFor(language.code) == null)) {
        throw StateError(
          'This guide has no ${language.label} translation yet. '
          'Choose another guide language.',
        );
      }
      await engine.setSpeechRate((store.speed * .5).clamp(.1, 1));
      for (final step in steps) {
        if (token != _generation) return;
        _pendingStep = step.number;
        final result = await engine
            .speak(step.narrationFor(language.code)!)
            .timeout(const Duration(minutes: 2));
        if (token != _generation) return;
        if (result != 1) throw StateError('Speech did not start.');
      }
    } catch (e) {
      if (token == _generation) {
        error = e is StateError
            ? e.message.toString()
            : 'Unable to play this guide. Check your installed voice and replay.';
      }
    } finally {
      if (token == _generation) {
        activeStep = null;
        _pendingStep = null;
        notifyListeners();
      }
    }
  }

  Future<void> stop() async {
    _generation++;
    activeStep = null;
    _pendingStep = null;
    await engine.stop();
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(engine.stop());
    super.dispose();
  }
}
