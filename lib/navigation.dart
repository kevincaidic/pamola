import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'app_state.dart';
import 'models/plant.dart';
import 'data/plant_catalog.dart';
import 'screens/camera_screen.dart';
import 'screens/preview_screen.dart';
import 'screens/plant_detail_screen.dart';
import 'screens/result_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/model_screen.dart';
import 'widgets/design.dart';

final palomaRoutes = RouteObserver<ModalRoute<dynamic>>();

class Flows {
  static Future<void> model(
    BuildContext context,
    AppState app,
    Plant plant,
  ) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ModelScreen(
          plantName: plant.name,
          asset: app.models.referenceFor(plant) ?? app.models.demoAsset,
          demo: app.models.referenceFor(plant) == null,
        ),
      ),
    );
  }

  static Future<void> plant(
    BuildContext context,
    AppState app,
    Plant plant, {
    ScanEntry? entry,
  }) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => PlantDetailScreen(app: app, plant: plant, entry: entry),
      ),
    );
  }

  static Future<void> result(
    BuildContext context,
    AppState app,
    ScanEntry entry,
  ) async {
    final plant = entry.result.status == IdentificationStatus.recognized
        ? PlantCatalog.find(entry.result.plantId)
        : null;
    if (plant != null) {
      await Flows.plant(context, app, plant, entry: entry);
    } else if (context.mounted) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(app: app, entry: entry),
        ),
      );
    }
  }

  static void library(
    BuildContext context,
    AppState app, {
    bool saved = false,
  }) {
    Navigator.popUntil(context, (route) => route.isFirst);
    app.showLibrary(savedOnly: saved);
  }

  static Future<void> chat(
    BuildContext context,
    AppState app,
    ChatContext plantContext, {
    XFile? initialImage,
  }) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(app: app, plantContext: plantContext, initialImage: initialImage),
      ),
    );
  }

  static Future<void> camera(
    BuildContext context,
    AppState app, {
    bool replace = false,
  }) async {
    final output = await Navigator.push<CameraOutput>(
      context,
      MaterialPageRoute(builder: (_) => CameraScreen(app: app)),
    );
    if (!context.mounted || output == null) return;
    if (output.gallery) {
      await gallery(context, app, replace: replace);
    } else if (output.image != null) {
      await import(context, app, output.image!, 'camera', replace: replace);
    }
  }

  static Future<void> gallery(
    BuildContext context,
    AppState app, {
    bool replace = false,
  }) async {
    try {
      final image = await app.media.pickGallery();
      if (image != null && context.mounted) {
        await import(context, app, image, 'gallery', replace: replace);
      }
    } catch (_) {
      if (context.mounted) {
        await showMessage(
          context,
          'Could not open the gallery. Please try again.',
        );
      }
    }
  }

  static Future<void> import(
    BuildContext context,
    AppState app,
    XFile image,
    String source, {
    bool replace = false,
  }) async {
    final navigator = Navigator.of(context);
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 20),
                Expanded(child: Text('Opening your photograph…')),
              ],
            ),
          ),
        ),
      ),
    );
    try {
      final name = await app.media.import(image);
      if (!context.mounted) {
        await app.discardImage(name);
        return;
      }
      navigator.pop();
      final route = MaterialPageRoute<void>(
        builder: (_) =>
            PreviewScreen(app: app, imageName: name, source: source),
      );
      if (replace) {
        unawaited(navigator.pushReplacement(route));
      } else {
        unawaited(navigator.push(route));
      }
    } catch (_) {
      if (context.mounted) {
        navigator.pop();
        await showMessage(
          context,
          'Could not open this photograph. Choose another supported image and try again.',
        );
      }
    }
  }
}
