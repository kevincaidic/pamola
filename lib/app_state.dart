import 'package:flutter/foundation.dart';
import 'models/plant.dart';
import 'services/local_store.dart';
import 'services/media_service.dart';
import 'services/plant_identification_service.dart';
import 'services/chat_service.dart';
import 'services/backend_chat_service.dart';
import 'services/speech_service.dart';
import 'services/model_asset_service.dart';

class AppState extends ChangeNotifier {
  AppState(
    this.store, {
    PlantIdentificationService? identification,
    ChatService? chat,
    MediaService? media,
  }) : identification = identification ?? DemoPlantIdentificationService(),
       chat =
           chat ??
           (BackendConfiguration.baseUrl.isEmpty
               ? DemoChatService()
               : BackendChatService()) {
    history = store.readHistory();
    bookmarks = store.bookmarks;
    this.media = media ?? MediaService(store);
    speech = SpeechService(store);
  }
  final LocalStore store;
  final PlantIdentificationService identification;
  final ChatService chat;
  final models = const ModelAssetService();
  late final MediaService media;
  late final SpeechService speech;
  late List<ScanEntry> history;
  late Set<String> bookmarks;
  int tab = 0;
  bool librarySavedOnly = false;
  bool get welcomed => store.welcomed;
  Future<void> welcome({int destination = 0}) async {
    await store.setWelcomed();
    tab = destination;
    notifyListeners();
  }

  void selectTab(int index) {
    tab = index;
    notifyListeners();
  }

  void showLibrary({bool savedOnly = false}) {
    tab = 1;
    librarySavedOnly = savedOnly;
    notifyListeners();
  }

  void filterLibrary(bool savedOnly) {
    librarySavedOnly = savedOnly;
    notifyListeners();
  }

  void notifySettings() {
    notifyListeners();
  }

  Future<void> toggleBookmark(String id) async {
    final next = {...bookmarks};
    if (!next.add(id)) next.remove(id);
    await store.setBookmarks(next);
    bookmarks = next;
    notifyListeners();
  }

  Future<ScanEntry> addScan(
    String imageName,
    IdentificationResult result,
  ) async {
    final entry = ScanEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      imageName: imageName,
      createdAt: DateTime.now(),
      result: result,
    );
    final next = [entry, ...history];
    await store.saveHistory(next);
    history = next;
    notifyListeners();
    return entry;
  }

  Future<void> deleteScan(ScanEntry entry) async {
    final next = history.where((e) => e.id != entry.id).toList();
    await store.saveHistory(next);
    history = next;
    if (!next.any((e) => e.imageName == entry.imageName)) {
      final file = store.image(entry.imageName);
      if (await file.exists()) await file.delete();
    }
    notifyListeners();
  }

  Future<void> clearHistory() async {
    final old = List<ScanEntry>.from(history);
    await store.saveHistory([]);
    history = [];
    for (final name in old.map((e) => e.imageName).toSet()) {
      final file = store.image(name);
      if (await file.exists()) await file.delete();
    }
    notifyListeners();
  }

  Future<void> discardImage(String name) async {
    if (history.any((e) => e.imageName == name)) return;
    final file = store.image(name);
    if (await file.exists()) await file.delete();
  }

  @override
  void dispose() {
    chat.dispose();
    speech.dispose();
    super.dispose();
  }
}
