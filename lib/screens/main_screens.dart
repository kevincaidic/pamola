import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app_state.dart';
import '../data/plant_catalog.dart';
import '../models/plant.dart';
import '../navigation.dart';
import '../widgets/design.dart';
import '../widgets/plant_model_thumbnail.dart';
import '../widgets/speech_language_picker.dart';
import 'welcome_screen.dart';

export 'welcome_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.app});
  final AppState app;
  @override
  Widget build(BuildContext context) {
    final compact =
        MediaQuery.sizeOf(context).height < 720 ||
        MediaQuery.textScalerOf(context).scale(14) > 19;
    return ListView(
      key: const PageStorageKey('home-scroll'),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
      children: [
        const Brand(),
        const SizedBox(height: 20),
        const Eyebrow('Your botanical companion'),
        const SizedBox(height: 8),
        Text(
          'What plant did you find today?',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 20),
        BotanicalCard(
          color: Palette.forest,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!compact) ...[
                const PlantPhoto('assets/plants/lagundi.jpg', height: 145),
                const SizedBox(height: 16),
              ],
              const Text(
                'Start with a leaf.',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Capture a plant. Let curiosity take root.',
                style: TextStyle(color: Palette.sage, height: 1.5),
              ),
              const SizedBox(height: 16),
              ActionButton(
                'Take a Photo',
                icon: Icons.camera_alt_outlined,
                onPressed: () => Flows.camera(context, app),
              ),
              const SizedBox(height: 10),
              ActionButton(
                'Choose from Gallery',
                icon: Icons.photo_library_outlined,
                secondary: true,
                onPressed: () => Flows.gallery(context, app),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          app.identification.isDemo
              ? 'Try a demo scan. Plant identification is not available yet; your photo will not be analyzed.'
              : 'Use good lighting and keep the leaves clearly visible.',
          style: const TextStyle(fontSize: 12, color: Palette.muted),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(
                'Meet the herbal plants',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'See all plants',
              onPressed: () => app.showLibrary(),
              icon: const Icon(Icons.arrow_forward),
            ),
          ],
        ),
        const Text('A small reference collection to explore.'),
        const SizedBox(height: 12),
        SizedBox(
          height: 255 * MediaQuery.textScalerOf(context).scale(12) / 12,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: PlantCatalog.plants.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final plant = PlantCatalog.plants[index];
              return SizedBox(
                width: 172,
                child: Material(
                  color: Palette.forest,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => Flows.plant(context, app, plant),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PlantPhoto(
                            plant.images.firstOrNull,
                            height: 128,
                            label: '${plant.name} reference photograph',
                          ),
                          const SizedBox(height: 10),
                          Text(
                            plant.name,
                            style: Theme.of(context).textTheme.titleMedium!
                                .copyWith(color: Colors.white),
                          ),
                          Text(
                            plant.scientificName,
                            style: const TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                              color: Palette.sage,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Your recent discoveries',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (app.history.isEmpty) ...[
          const Text('Your first discovery starts with a photo.'),
          const SizedBox(height: 6),
          const Text(
            'Scan results will appear here, including clearly labeled demo results.',
            style: TextStyle(fontSize: 12),
          ),
        ] else
          ...app.history
              .take(3)
              .map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ScanTile(app: app, entry: entry),
                ),
              ),
        const SizedBox(height: 20),
        const Notice(
          'Grow your knowledge, thoughtfully. Identification supports learning and should be verified before use.',
        ),
      ],
    );
  }
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.app});
  final AppState app;
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with WidgetsBindingObserver {
  final search = TextEditingController();
  final rotation = ValueNotifier<double>(-.44);
  Timer? rotationTimer;
  bool foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncRotation();
  }

  @override
  void didUpdateWidget(LibraryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncRotation();
  }

  void _syncRotation() {
    final enabled =
        foreground &&
        (ModalRoute.isCurrentOf(context) ?? true) &&
        widget.app.tab == 1 &&
        TickerMode.of(context) &&
        !MediaQuery.disableAnimationsOf(context) &&
        MediaQuery.viewInsetsOf(context).bottom == 0;
    if (!enabled) {
      rotationTimer?.cancel();
      rotationTimer = null;
    } else {
      rotationTimer ??= Timer.periodic(const Duration(milliseconds: 50), (_) {
        rotation.value = (rotation.value + math.pi * 2 / 400) % (math.pi * 2);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    _syncRotation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    rotationTimer?.cancel();
    rotation.dispose();
    search.dispose();
    super.dispose();
  }

  Widget _filter(String label, bool saved) {
    final selected = widget.app.librarySavedOnly == saved;
    return Expanded(
      child: Semantics(
        selected: selected,
        child: FilledButton(
          onPressed: () => widget.app.filterLibrary(saved),
          style: FilledButton.styleFrom(
            backgroundColor: selected ? Palette.green : Palette.sage,
            foregroundColor: selected ? Colors.white : Palette.forest,
            minimumSize: const Size(48, 44),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            textStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(label),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final plants = PlantCatalog.search(
      search.text,
      saved: app.librarySavedOnly ? app.bookmarks : null,
    );
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return ListView(
      key: const PageStorageKey('library-scroll'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 120),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Plant Library',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 26,
                  letterSpacing: -.6,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Scan Plant',
              icon: const Icon(Icons.camera_alt_outlined, size: 22),
              onPressed: () => Flows.camera(context, app),
            ),
          ],
        ),
        const Text(
          'Explore plants and open their 3D viewer.',
          style: TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: search,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Search plants or scientific names',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: search.text.isNotEmpty
                ? IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      search.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close, size: 18),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _filter('All plants', false),
            const SizedBox(width: 10),
            _filter('Saved plants', true),
          ],
        ),
        const SizedBox(height: 18),
        if (plants.isEmpty)
          EmptyState(
            title: app.librarySavedOnly && search.text.isEmpty
                ? 'Your little plant collection'
                : 'No plants found',
            message: app.librarySavedOnly && search.text.isEmpty
                ? 'Tap a bookmark to keep your favorites here.'
                : 'Try a common or scientific name, or explore all plants.',
            icon: app.librarySavedOnly ? Icons.bookmark_outline : Icons.search,
            action: 'Explore All Plants',
            onAction: () {
              search.clear();
              app.filterLibrary(false);
              setState(() {});
            },
          )
        else ...[
          Eyebrow('${plants.length} plants • sample catalog'),
          const SizedBox(height: 2),
          Text(
            reducedMotion
                ? '3D previews • motion reduced'
                : '3D previews rotate automatically',
            style: const TextStyle(fontSize: 10, color: Palette.muted),
          ),
          const SizedBox(height: 10),
          ...plants.map(
            (plant) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PlantTile(app: app, plant: plant, rotation: rotation),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Generic 3D demos • species-specific models not yet available.',
            style: TextStyle(fontSize: 10, color: Palette.muted),
          ),
        ],
      ],
    );
  }
}

class PlantTile extends StatelessWidget {
  const PlantTile({
    super.key,
    required this.app,
    required this.plant,
    required this.rotation,
  });
  final AppState app;
  final Plant plant;
  final ValueNotifier<double> rotation;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: Palette.forest.withValues(alpha: .04),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Material(
      color: Palette.forest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Palette.green),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Flows.plant(context, app, plant),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              PlantModelThumbnail(
                rotation: rotation,
                plantName: plant.name,
                phase: PlantCatalog.plants.indexOf(plant) * .8,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plant.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      plant.scientificName,
                      style: const TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: Palette.sage,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 42,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: app.bookmarks.contains(plant.id)
                          ? 'Unsave ${plant.name}'
                          : 'Save ${plant.name}',
                      onPressed: () => app.toggleBookmark(plant.id),
                      icon: Icon(
                        app.bookmarks.contains(plant.id)
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                        color: Palette.sage,
                        size: 21,
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: 12),
                    const Icon(
                      Icons.chevron_right,
                      size: 22,
                      color: Palette.sage,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.app});
  final AppState app;
  @override
  Widget build(BuildContext context) => ListView(
    key: const PageStorageKey('history-scroll'),
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
    children: [
      const Eyebrow('Your field notes'),
      const SizedBox(height: 8),
      Text('Scan History', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 8),
      const Text('Your plant scans, saved on this device.'),
      const SizedBox(height: 24),
      if (app.history.isEmpty)
        EmptyState(
          icon: Icons.history,
          title: 'Your discoveries belong here',
          message: 'Take a plant photograph to begin your field notes.',
          action: 'Scan Plant',
          onAction: () => Flows.camera(context, app),
        )
      else
        ...app.history.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: BotanicalCard(
              padding: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScanTile(app: app, entry: entry, delete: true),
                  const SizedBox(height: 8),
                  if (entry.result.isDemo)
                    const PlantBadge(
                      'Demo • classifier not connected',
                      caution: true,
                    ),
                  const SizedBox(height: 12),
                  ActionButton(
                    'Open Result',
                    secondary: true,
                    icon: Icons.arrow_forward,
                    onPressed: () => Flows.result(context, app, entry),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

class ScanTile extends StatelessWidget {
  const ScanTile({
    super.key,
    required this.app,
    required this.entry,
    this.delete = false,
  });
  final AppState app;
  final ScanEntry entry;
  final bool delete;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 64,
        child: PlantPhoto(
          app.store.image(entry.imageName).path,
          local: true,
          height: 72,
          label: 'Your scanned plant photograph',
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              PlantCatalog.find(entry.result.plantId)?.name ??
                  'Unidentified Plant',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              scanDate(context, entry.createdAt),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              '${entry.result.isDemo ? 'Demo • ' : ''}${entry.result.status.name}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      IconButton(
        tooltip: delete ? 'Delete scan' : 'Open scan',
        icon: Icon(delete ? Icons.delete_outline : Icons.arrow_forward),
        onPressed: () async {
          if (!delete) {
            await Flows.result(context, app, entry);
            return;
          }
          if (await confirmDelete(
            context,
            'Delete this scan?',
            'The saved photograph and this history entry will be deleted from your device.',
          )) {
            await app.deleteScan(entry);
          }
        },
      ),
    ],
  );
}

String scanDate(BuildContext context, DateTime date) =>
    '${MaterialLocalizations.of(context).formatMediumDate(date.toLocal())} • ${TimeOfDay.fromDateTime(date.toLocal()).format(context)}';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.app});
  final AppState app;
  Future<void> _speed(BuildContext context) async {
    final speed = await showDialog<double>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Speech speed'),
        children: [
          for (final option in [
            (.75, 'Relaxed • 0.75×'),
            (1.0, 'Natural • 1.0×'),
            (1.25, 'Brisk • 1.25×'),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, option.$1),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(option.$2),
              ),
            ),
        ],
      ),
    );
    if (speed != null) {
      await app.speech.stop();
      await app.store.setSpeed(speed);
      app.notifySettings();
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    key: const PageStorageKey('settings-scroll'),
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
    children: [
      const Eyebrow('Make yourself at home'),
      const SizedBox(height: 8),
      Text('Settings', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 24),
      const Eyebrow('Voice guides'),
      const SizedBox(height: 12),
      BotanicalCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'A pace that feels right',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text('Current speed: ${app.store.speed}×'),
            const SizedBox(height: 16),
            ActionButton(
              'Change Speech Speed',
              secondary: true,
              icon: Icons.volume_up_outlined,
              onPressed: () => _speed(context),
            ),
            const SizedBox(height: 10),
            ActionButton(
              'Choose Available Voice',
              secondary: true,
              icon: Icons.record_voice_over_outlined,
              onPressed: () async {
                await app.speech.initialize();
                if (!context.mounted) return;
                final voices = app.speech.availableVoices;
                if (voices.isEmpty) {
                  await showMessage(
                    context,
                    app.speech.error ??
                        app.speech.unavailableMessage(app.speech.language),
                  );
                  return;
                }
                final voice = await showDialog<Map<String, String>>(
                  context: context,
                  builder: (context) => SimpleDialog(
                    title: Text(
                      'Available ${app.speech.language.label} voices',
                    ),
                    children: voices
                        .map(
                          (voice) => SimpleDialogOption(
                            onPressed: () => Navigator.pop(context, voice),
                            child: Text(
                              '${voice['locale']} • ${voice['name']}',
                            ),
                          ),
                        )
                        .toList(),
                  ),
                );
                if (voice != null) {
                  await app.speech.selectVoice(voice);
                  if (app.speech.error != null && context.mounted) {
                    await showMessage(context, app.speech.error!);
                  }
                }
              },
            ),
            const SizedBox(height: 10),
            SpeechLanguageControl(speech: app.speech),
            TextButton.icon(
              onPressed: () async {
                await app.speech.refreshVoices();
                if (!context.mounted) return;
                await showMessage(
                  context,
                  app.speech.error ?? 'Voice list updated.',
                );
              },
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Refresh voice list'),
            ),
            const SizedBox(height: 12),
            const Text(
              'English, Tagalog and Cebuano sample guide text is available. '
              'Audio depends on installed offline voices. The rest of the app stays in English.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      const Eyebrow('Your collection'),
      const SizedBox(height: 12),
      ActionButton(
        'Saved Plants',
        secondary: true,
        icon: Icons.bookmark_outline,
        onPressed: () => app.showLibrary(savedOnly: true),
      ),
      const SizedBox(height: 10),
      ActionButton(
        'Clear Scan History',
        secondary: true,
        icon: Icons.delete_outline,
        onPressed: () async {
          if (app.history.isEmpty) {
            await showMessage(context, 'Your scan history is already empty.');
            return;
          }
          if (await confirmDelete(
            context,
            'Clear all scan history?',
            'This deletes every scan entry and its stored photograph. Your bookmarks remain saved.',
          )) {
            await app.clearHistory();
          }
        },
      ),
      const SizedBox(height: 24),
      const Eyebrow('About & privacy'),
      const SizedBox(height: 12),
      ActionButton(
        'Welcome Screen',
        secondary: true,
        icon: Icons.eco_outlined,
        onPressed: () => Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (welcomeContext) => WelcomeScreen(
              app: app,
              onGetStarted: () {
                app.selectTab(0);
                Navigator.pop(welcomeContext);
              },
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      ActionButton(
        'About PAMOLA',
        secondary: true,
        icon: Icons.info_outline,
        onPressed: () => showMessage(
          context,
          'PAMOLA 1.0\n\nExplore herbal plants, sample guides and 3D demos. No account or sign-in is needed. Plant identification and the assistant currently provide demo responses. Preparation content has not been pharmacist reviewed. Photo sources and licenses appear in each plant profile.',
        ),
      ),
      const SizedBox(height: 16),
      const Notice(
        'No account is needed. Scan photos, saved plants and settings are stored locally. PAMOLA does not sync them between devices or upload photos or chat messages. The gallery gives PAMOLA access only to photos you select. Clearing scan history removes its saved photo copies, leaving your gallery originals and saved plants unchanged. Clearing app data or uninstalling can remove your local collection.',
      ),
      const SizedBox(height: 20),
      TextButton(
        onPressed: () => launchUrl(
          Uri.parse('https://powo.science.kew.org/'),
          mode: LaunchMode.externalApplication,
        ),
        child: const Text('Explore botanical references'),
      ),
      const Text(
        'Made for learning. Rooted in care.',
        textAlign: TextAlign.center,
      ),
    ],
  );
}
