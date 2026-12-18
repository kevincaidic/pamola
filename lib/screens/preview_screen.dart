import 'dart:async';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data/plant_catalog.dart';
import '../models/plant.dart';
import '../navigation.dart';
import '../widgets/design.dart';
import 'plant_detail_screen.dart';
import 'result_screen.dart';

class PreviewScreen extends StatefulWidget {
  const PreviewScreen({
    super.key,
    required this.app,
    required this.imageName,
    required this.source,
  });
  final AppState app;
  final String imageName, source;
  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  DemoScenario scenario = DemoScenario.unknown;
  bool analyzing = false;
  int generation = 0;
  Future<void> _identify() async {
    if (analyzing) return;
    setState(() => analyzing = true);
    final token = ++generation;
    IdentificationResult result;
    try {
      result = await widget.app.identification.identify(
        widget.app.store.image(widget.imageName),
        scenario: scenario,
      );
    } catch (_) {
      result = IdentificationResult(
        status: IdentificationStatus.failure,
        isDemo: widget.app.identification.isDemo,
        message:
            'Could not access this photograph. Choose another image and retry.',
      );
    }
    if (!mounted || token != generation) return;
    try {
      final entry = await widget.app.addScan(widget.imageName, result);
      if (!mounted) return;
      final plant = result.status == IdentificationStatus.recognized
          ? PlantCatalog.find(result.plantId)
          : null;
      unawaited(
        Navigator.pushReplacement<void, void>(
          context,
          MaterialPageRoute(
            builder: (_) => plant == null
                ? ResultScreen(app: widget.app, entry: entry)
                : PlantDetailScreen(
                    app: widget.app,
                    plant: plant,
                    entry: entry,
                  ),
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => analyzing = false);
        await showMessage(context, 'Could not save this scan. Please retry.');
      }
    }
  }

  @override
  void dispose() {
    generation++;
    unawaited(widget.app.discardImage(widget.imageName));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(analyzing ? 'Identification' : 'Photo Preview')),
    body: SafeArea(
      child: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            PlantPhoto(
              widget.app.store.image(widget.imageName).path,
              local: true,
              fit: BoxFit.contain,
              height: analyzing ? 200 : 280,
              label: 'Selected plant photograph',
            ),
            const SizedBox(height: 24),
            if (analyzing) ...[
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 20),
              Text(
                widget.app.identification.isDemo
                    ? 'Preparing a demo result…'
                    : 'Analyzing your plant…',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Text(
                widget.app.identification.isDemo
                    ? 'Demonstrating the identification flow. No visual analysis is performed.'
                    : 'Checking visual features.',
              ),
              if (widget.app.identification.isDemo) ...[
                const SizedBox(height: 20),
                const Notice(
                  'Demo result — classifier not connected',
                  caution: true,
                ),
              ],
            ] else ...[
              const Eyebrow('One photo. A new discovery.'),
              const SizedBox(height: 8),
              Text(
                'Ready to identify?',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              const Text(
                'Check that the leaves are sharp, well lit and clearly visible. You can replace the photo before continuing.',
              ),
              const SizedBox(height: 20),
              if (widget.app.identification.isDemo) ...[
                const Notice(
                  'Demo mode • classifier not connected. Your photograph will not be analyzed or assigned a real plant prediction.',
                  caution: true,
                ),
                const SizedBox(height: 16),
                const Text('Preview a demo outcome'),
                const SizedBox(height: 8),
                DropdownButtonFormField<DemoScenario>(
                  initialValue: scenario,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Demo outcome'),
                  items: const [
                    DropdownMenuItem(
                      value: DemoScenario.unknown,
                      child: Text('Unknown plant'),
                    ),
                    DropdownMenuItem(
                      value: DemoScenario.recognized,
                      child: Text('Example Lagundi result'),
                    ),
                    DropdownMenuItem(
                      value: DemoScenario.uncertain,
                      child: Text('Uncertain result'),
                    ),
                    DropdownMenuItem(
                      value: DemoScenario.failure,
                      child: Text('Analysis error'),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => scenario = value ?? DemoScenario.unknown),
                ),
                const SizedBox(height: 16),
              ],
              ActionButton(
                'Identify Plant',
                icon: Icons.eco_outlined,
                onPressed: _identify,
              ),
              const SizedBox(height: 12),
              ActionButton(
                widget.source == 'camera'
                    ? 'Retake Photo'
                    : 'Choose Another Image',
                secondary: true,
                icon: widget.source == 'camera'
                    ? Icons.camera_alt_outlined
                    : Icons.photo_library_outlined,
                onPressed: () => widget.source == 'camera'
                    ? Flows.camera(context, widget.app, replace: true)
                    : Flows.gallery(context, widget.app, replace: true),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
