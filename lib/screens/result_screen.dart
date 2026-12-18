import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models/plant.dart';
import '../navigation.dart';
import '../widgets/design.dart';
import 'preview_screen.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.app, required this.entry});
  final AppState app;
  final ScanEntry entry;
  @override
  Widget build(BuildContext context) {
    final failed = entry.result.status == IdentificationStatus.failure;
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Result')),
      body: SafeArea(
        child: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              PlantPhoto(
                app.store.image(entry.imageName).path,
                local: true,
                height: 240,
                label: 'Your selected photograph',
              ),
              const SizedBox(height: 24),
              if (entry.result.isDemo) ...[
                const PlantBadge(
                  'Demo result — classifier not connected',
                  caution: true,
                ),
                const SizedBox(height: 16),
              ],
              Text(
                failed
                    ? 'Something interrupted the scan.'
                    : "We couldn't confidently identify this plant.",
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Text(
                entry.result.isDemo
                    ? 'Demo outcome: ${entry.result.status.name}. The classifier is not connected and your photograph has not been analyzed.'
                    : entry.result.message.isNotEmpty
                    ? entry.result.message
                    : 'Try a clear photograph of the leaves and the whole plant. This may be outside the supported catalog.',
              ),
              const SizedBox(height: 24),
              if (failed) ...[
                ActionButton(
                  'Retry Identification',
                  icon: Icons.refresh,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => PreviewScreen(
                        app: app,
                        imageName: entry.imageName,
                        source: 'gallery',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              ActionButton(
                'Retake Photo',
                icon: Icons.camera_alt_outlined,
                onPressed: () => Flows.camera(context, app),
              ),
              const SizedBox(height: 12),
              ActionButton(
                'Choose Another Image',
                icon: Icons.photo_library_outlined,
                secondary: true,
                onPressed: () => Flows.gallery(context, app),
              ),
              const SizedBox(height: 12),
              ActionButton(
                'Browse Plant Library',
                icon: Icons.menu_book_outlined,
                secondary: true,
                onPressed: () => Flows.library(context, app),
              ),
              const SizedBox(height: 24),
              const Notice(
                'Never consume a plant based on a photograph alone. Verify its identity and use reviewed guidance.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
