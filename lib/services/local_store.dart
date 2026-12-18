import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/plant.dart';

class LocalStore {
  LocalStore(this.preferences, this.directory);
  final SharedPreferences preferences;
  final Directory directory;

  Map<String, dynamic>? get pendingChatPicker {
    final value = preferences.getString('chat_image_picker');
    if (value == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(value) as Map);
    } catch (_) {
      return null;
    }
  }

  Future<void> setChatPickerContext(ChatContext? context) async {
    if (context == null) {
      await preferences.remove('chat_image_picker');
    } else {
      await preferences.setString('chat_image_picker', jsonEncode({
        'plantId': context.plant?.id,
        'stepNumber': context.step?.number,
      }));
    }
  }
  static Future<LocalStore> open() async {
    final prefs = await SharedPreferences.getInstance();
    final root = await getApplicationDocumentsDirectory();
    final directory = Directory('${root.path}/paloma_scans');
    await directory.create(recursive: true);
    final store = LocalStore(prefs, directory);
    if (Platform.isAndroid) await store.migrateLegacy();
    return store;
  }

  Future<void> migrateLegacy() async {
    if (preferences.getBool('native_migration_complete') == true) return;
    try {
      final previous = await const MethodChannel(
        'paloma/legacy_migration',
      ).invokeMapMethod<String, dynamic>('readLegacyState');
      if (previous == null) return;
      if (previous['welcomed'] == true) await setWelcomed();
      final saved = (previous['bookmarks'] as List? ?? [])
          .whereType<String>()
          .toSet();
      await setBookmarks({...bookmarks, ...saved});
      if (!preferences.containsKey('speech_speed')) {
        await setSpeed((previous['speed'] as num?)?.toDouble() ?? 1);
      }
      if (previous['voice'] is String && voiceName == null) {
        await setVoice(previous['voice'] as String);
      }
      final entries = readHistory();
      final rows = jsonDecode(previous['history'] as String? ?? '[]') as List;
      final root = Directory(previous['photoRoot'] as String);
      for (final row in rows.whereType<Map>()) {
        try {
          final id = '${row['id']}';
          if (entries.any((entry) => entry.id == id)) continue;
          final source = File(row['image'] as String);
          final name =
              'legacy-${id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '')}.jpg';
          if (await source.exists() &&
              await root.exists() &&
              await source.parent.resolveSymbolicLinks() ==
                  await root.resolveSymbolicLinks()) {
            await source.copy(image(name).path);
          }
          entries.add(
            ScanEntry(
              id: id,
              imageName: name,
              createdAt: DateTime.fromMillisecondsSinceEpoch(
                (row['time'] as num).toInt(),
              ),
              result: IdentificationResult(
                status: IdentificationStatus.values.byName(
                  '${row['status']}'.toLowerCase(),
                ),
                plantId: (row['plant'] as String?)?.isEmpty == false
                    ? row['plant'] as String
                    : null,
                confidence: (row['confidence'] as num?)?.toDouble(),
                isDemo: row['demo'] == true,
                message: row['message'] as String? ?? '',
              ),
            ),
          );
        } catch (error) {
          debugPrint('An invalid legacy entry could not be imported: $error');
        }
      }
      entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      await saveHistory(entries);
      await preferences.setBool('native_migration_complete', true);
    } on MissingPluginException {
      // No previous Android installation on this platform.
    } catch (error) {
      // A damaged legacy record must not prevent the Flutter app from starting.
      // Leave the completion flag unset so the migration can be retried.
      debugPrint('Legacy data migration could not finish: $error');
    }
  }

  File image(String name) {
    if (name.contains('/') ||
        name.contains('\\') ||
        name == '.' ||
        name == '..') {
      throw ArgumentError('Image names must be local filenames.');
    }
    return File('${directory.path}/$name');
  }

  bool get welcomed => preferences.getBool('welcomed') ?? false;
  Set<String> get bookmarks =>
      (preferences.getStringList('bookmarks') ?? []).toSet();
  double get speed => preferences.getDouble('speech_speed') ?? 1;
  String? get voiceName => preferences.getString('voice_name');
  String? get voiceLocale => preferences.getString('voice_locale');
  String get speechLanguage => preferences.getString('speech_language') ?? 'en';

  Future<void> setSpeechLanguage(String code) async {
    await preferences.setString('speech_language', code);
  }

  Future<void> setWelcomed() async {
    await preferences.setBool('welcomed', true);
  }

  Future<void> setBookmarks(Set<String> ids) async {
    await preferences.setStringList('bookmarks', ids.toList());
  }

  Future<void> setSpeed(double speed) async {
    await preferences.setDouble('speech_speed', speed);
  }

  Future<void> setVoice(String name, {String? locale}) async {
    await preferences.setString('voice_name', name);
    if (locale != null) await preferences.setString('voice_locale', locale);
  }

  List<ScanEntry> readHistory() {
    final entries = <ScanEntry>[];
    try {
      final rows =
          jsonDecode(preferences.getString('scan_history') ?? '[]') as List;
      for (final row in rows) {
        try {
          entries.add(
            ScanEntry.fromJson(Map<String, dynamic>.from(row as Map)),
          );
        } catch (error) {
          debugPrint('Ignoring an invalid local scan entry: $error');
        }
      }
    } catch (error) {
      debugPrint('Unable to decode local history: $error');
    }
    entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  Future<void> saveHistory(List<ScanEntry> entries) async {
    await preferences.setString(
      'scan_history',
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }
}
