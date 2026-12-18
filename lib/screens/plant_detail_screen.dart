import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app_state.dart';
import '../models/plant.dart';
import '../navigation.dart';
import '../widgets/design.dart';
import '../widgets/floating_assistant.dart';
import '../widgets/native_demo_viewer.dart';
import '../widgets/speech_language_picker.dart';
import 'model_screen.dart';

class PlantDetailScreen extends StatefulWidget {
  const PlantDetailScreen({
    super.key,
    required this.app,
    required this.plant,
    this.entry,
  });
  final AppState app;
  final Plant plant;
  final ScanEntry? entry;
  @override
  State<PlantDetailScreen> createState() => _PlantDetailScreenState();
}

class _PlantDetailScreenState extends State<PlantDetailScreen> with RouteAware {
  bool visible = true;
  ModalRoute<dynamic>? subscribed;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != subscribed) {
      palomaRoutes.unsubscribe(this);
      subscribed = route;
      if (route != null) palomaRoutes.subscribe(this, route);
    }
  }

  @override
  void didPushNext() {
    unawaited(widget.app.speech.stop());
    setState(() => visible = false);
  }

  @override
  void didPopNext() {
    if (mounted) setState(() => visible = true);
  }

  @override
  void dispose() {
    palomaRoutes.unsubscribe(this);
    unawaited(widget.app.speech.stop());
    super.dispose();
  }

  Future<void> _source(String url) async {
    try {
      if (!await launchUrl(
            Uri.parse(url),
            mode: LaunchMode.externalApplication,
          ) &&
          mounted) {
        await showMessage(
          context,
          'No browser is available to open this source.',
        );
      }
    } catch (_) {
      if (mounted) await showMessage(context, 'Could not open this source.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app, plant = widget.plant, entry = widget.entry;
    return AnimatedBuilder(
      animation: app,
      builder: (_, _) => Scaffold(
        appBar: AppBar(
          toolbarHeight: 44,
          title: const Text(
            'Plant Library',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          actions: [
            IconButton(
              tooltip: app.bookmarks.contains(plant.id)
                  ? 'Unsave ${plant.name}'
                  : 'Save ${plant.name}',
              onPressed: () => app.toggleBookmark(plant.id),
              icon: Icon(
                app.bookmarks.contains(plant.id)
                    ? Icons.bookmark
                    : Icons.bookmark_outline,
              ),
            ),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: ContentWidth(
            child: ListView(
              key: const PageStorageKey('plant-detail-scroll'),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 124),
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final height = (MediaQuery.sizeOf(context).height * .38)
                        .clamp(220.0, 380.0)
                        .clamp(0.0, constraints.maxWidth);
                    return SizedBox(
                      height: height,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: visible
                                ? plant.modelAsset == null
                                      ? NativeDemoViewer(
                                          asset: app.models.demoAsset,
                                          plantName: plant.name,
                                          embedded: true,
                                          viewportHeight: height,
                                        )
                                      : ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          child: SingleChildScrollView(
                                            child: ModelPanel(
                                              plantName: plant.name,
                                              asset: plant.modelAsset!,
                                              demo: false,
                                            ),
                                          ),
                                        )
                                : const SizedBox(),
                          ),
                          if (plant.modelAsset == null)
                            const Positioned(
                              left: 12,
                              top: 12,
                              child: Text(
                                'Demo model',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Palette.green,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          Positioned(
                            right: 8,
                            top: 6,
                            child: TextButton.icon(
                              onPressed: () => Flows.model(context, app, plant),
                              icon: const Icon(
                                Icons.view_in_ar_outlined,
                                size: 15,
                              ),
                              label: const Text('3D View'),
                              style: TextButton.styleFrom(
                                backgroundColor: Palette.sage,
                                foregroundColor: Palette.forest,
                                textStyle: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const Positioned(
                            left: 8,
                            right: 8,
                            bottom: 10,
                            child: IgnorePointer(
                              child: Text(
                                'Drag to rotate • Pinch to zoom',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Palette.muted,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  plant.name,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                Text(
                  plant.scientificName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                    color: Palette.forest,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'About this plant',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '${plant.description.split('. ').first.replaceAll(RegExp(r'\.$'), '')}.',
                  style: const TextStyle(color: Palette.ink, fontSize: 13),
                ),
                const SizedBox(height: 10),
                const Divider(color: Palette.border),
                const SizedBox(height: 6),
                PreparationPanel(app: app, plant: plant),
                if (entry != null) ...[
                  const SizedBox(height: 20),
                  if (entry.result.isDemo)
                    const Notice(
                      'Demo result • classifier not connected. This example was selected, not identified from your photograph.',
                      caution: true,
                    ),
                  const SizedBox(height: 12),
                  PlantPhoto(
                    app.store.image(entry.imageName).path,
                    local: true,
                    height: 100,
                    label: 'Your scanned photograph',
                  ),
                  if (entry.result.confidence != null)
                    Text(
                      'Classifier confidence: ${(entry.result.confidence! * 100).round()}%',
                    ),
                ],
                const SizedBox(height: 16),
                ExpansionTile(
                  key: PageStorageKey('plant-details-${plant.id}'),
                  tilePadding: EdgeInsets.zero,
                  title: const Text(
                    'Plant details & references',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(plant.description),
                          const SizedBox(height: 12),
                          for (final detail in plant.characteristics)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text('• $detail'),
                            ),
                          Text('Plant parts: ${plant.parts.join(' • ')}'),
                          if (plant.localNames.isNotEmpty)
                            Text('Local names: ${plant.localNames.join(', ')}'),
                          const SizedBox(height: 12),
                          if (plant.modelAsset == null)
                            const Text(
                              'The 3D study is a generic demo. A species-specific reference model is not available yet.',
                            ),
                          const SizedBox(height: 12),
                          Notice(plant.precautions.join('\n\n'), caution: true),
                          const SizedBox(height: 12),
                          Text(
                            plant.traditionalUses ??
                                'Reviewed traditional-use information has not been supplied.',
                          ),
                          for (final source in plant.sources)
                            TextButton.icon(
                              onPressed: () => _source(source.url),
                              icon: const Icon(Icons.open_in_new, size: 16),
                              label: Text(source.title),
                            ),
                          Text(
                            plant.reviewDate == null
                                ? 'Sample content • not yet reviewed'
                                : 'Content reviewed: ${plant.reviewDate}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        floatingActionButton:
            visible && MediaQuery.viewInsetsOf(context).bottom == 0
            ? FloatingAssistant(
                onPressed: () =>
                    Flows.chat(context, app, ChatContext(plant: plant)),
              )
            : null,
        floatingActionButtonLocation: const _PlantAssistantLocation(),
        bottomNavigationBar: plant.guide == null
            ? null
            : VoiceGuideDock(app: app, plant: plant),
      ),
    );
  }
}

class _PlantAssistantLocation extends FloatingActionButtonLocation {
  const _PlantAssistantLocation();
  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) => Offset(
    geometry.scaffoldSize.width - geometry.floatingActionButtonSize.width - 16,
    geometry.contentTop + 56,
  );
}

Future<void> _listen(
  BuildContext context,
  AppState app,
  List<PreparationStep> steps,
) async {
  await app.speech.play(steps);
  if (app.speech.error != null && context.mounted) {
    await showMessage(context, app.speech.error!);
  }
}

class PreparationPanel extends StatelessWidget {
  const PreparationPanel({super.key, required this.app, required this.plant});
  final AppState app;
  final Plant plant;
  @override
  Widget build(BuildContext context) {
    final guide = plant.guide;
    if (guide == null) {
      return const EmptyState(
        title: 'A guide is growing',
        message:
            'Preparation instructions are not available for this plant yet.',
      );
    }
    return AnimatedBuilder(
      animation: app.speech,
      builder: (_, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Preparation Guide',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (guide.isSample)
                      const Text(
                        'Sample content',
                        style: TextStyle(fontSize: 10, color: Palette.muted),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => _listen(context, app, guide.steps),
                icon: const Icon(Icons.volume_up_outlined, size: 14),
                label: const Text('Listen to Guide'),
                style: FilledButton.styleFrom(
                  backgroundColor: Palette.forest,
                  minimumSize: const Size(48, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(fontSize: 11),
                  shape: const StadiumBorder(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SpeechLanguageControl(speech: app.speech, compact: true),
          for (final step in guide.steps)
            Container(
              margin: const EdgeInsets.only(bottom: 3),
              decoration: BoxDecoration(
                color: app.speech.activeStep == step.number
                    ? Palette.sage
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Theme(
                data: Theme.of(context).copyWith(
                  dividerColor: Colors.transparent,
                  listTileTheme: const ListTileThemeData(
                    dense: true,
                    minLeadingWidth: 26,
                    horizontalTitleGap: 10,
                  ),
                ),
                child: ExpansionTile(
                  key: PageStorageKey('guide-${plant.id}-${step.number}'),
                  tilePadding: const EdgeInsets.only(left: 0, right: 0),
                  childrenPadding: const EdgeInsets.fromLTRB(38, 0, 8, 12),
                  leading: CircleAvatar(
                    radius: 13,
                    backgroundColor: Palette.sage,
                    child: Text(
                      '${step.number}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Palette.forest,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  title: Text(
                    step.textFor(app.speech.language.code)?.title ?? step.title,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Palette.forest,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    step.textFor(app.speech.language.code)?.text ?? step.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Palette.muted),
                  ),
                  trailing: IconButton(
                    tooltip: 'Listen to step ${step.number}',
                    icon: const Icon(Icons.volume_up_outlined, size: 18),
                    onPressed: () => _listen(context, app, [step]),
                  ),
                  children: [
                    Text(
                      step.textFor(app.speech.language.code)?.text ?? step.text,
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => Flows.chat(
                        context,
                        app,
                        ChatContext(plant: plant, step: step),
                      ),
                      icon: const Icon(Icons.auto_awesome_outlined, size: 16),
                      label: const Text('Ask about this step'),
                    ),
                  ],
                ),
              ),
            ),
          if (guide.isSample)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Sample guide • not pharmacist reviewed. Verify before use.',
                style: TextStyle(fontSize: 11, color: Palette.muted),
              ),
            ),
          ExpansionTile(
            key: PageStorageKey('guide-materials-${plant.id}'),
            tilePadding: EdgeInsets.zero,
            title: const Text(
              'Materials & precautions',
              style: TextStyle(fontSize: 13),
            ),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Plant part: ${guide.part}'),
                    const SizedBox(height: 8),
                    for (final material in guide.materials) Text('• $material'),
                    const SizedBox(height: 12),
                    Notice(guide.precautions.join('\n\n'), caution: true),
                    const SizedBox(height: 8),
                    Text(
                      'Content source: ${guide.source}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class VoiceGuideDock extends StatelessWidget {
  const VoiceGuideDock({super.key, required this.app, required this.plant});
  final AppState app;
  final Plant plant;
  Future<void> _speed(BuildContext context) async {
    final speed = await showDialog<double>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Speech speed'),
        children: [
          for (final value in [.75, 1.0, 1.25])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, value),
              child: Text('$value×'),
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
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: app.speech,
    builder: (_, _) {
      final speaking = app.speech.activeStep != null;
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  color: Palette.sage,
                  border: Border.all(color: Palette.border),
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Choose guide language',
                      onPressed: () =>
                          showSpeechLanguagePicker(context, app.speech),
                      icon: const Icon(
                        Icons.translate,
                        size: 18,
                        color: Palette.forest,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        speaking
                            ? '${app.speech.language.shortLabel} · Step ${app.speech.activeStep}'
                            : '${app.speech.language.label} guide',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Palette.forest,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton.filled(
                      tooltip: speaking
                          ? 'Stop voice guide'
                          : 'Play voice guide',
                      onPressed: () => speaking
                          ? app.speech.stop()
                          : _listen(context, app, plant.guide!.steps),
                      style: IconButton.styleFrom(
                        backgroundColor: Palette.forest,
                      ),
                      icon: Icon(
                        speaking
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Stop',
                      onPressed: () => app.speech.stop(),
                      icon: const Icon(
                        Icons.stop_rounded,
                        size: 18,
                        color: Palette.forest,
                      ),
                    ),
                    TextButton(
                      onPressed: () => _speed(context),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                      child: Text(
                        '${app.store.speed}×',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Palette.forest,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'Sample guide • Verify before use',
                style: TextStyle(fontSize: 10, color: Palette.muted),
              ),
            ],
          ),
        ),
      );
    },
  );
}
