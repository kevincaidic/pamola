import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paloma/main.dart';
import 'package:paloma/app_state.dart';
import 'package:paloma/data/plant_catalog.dart';
import 'package:paloma/services/local_store.dart';
import 'package:paloma/widgets/design.dart';
import 'package:paloma/widgets/floating_assistant.dart';
import 'package:paloma/screens/main_screens.dart';
import 'package:paloma/services/demo_mesh.dart';
import 'package:paloma/widgets/native_demo_viewer.dart';
import 'package:paloma/widgets/plant_model_thumbnail.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('PalomaSans');
    for (final name in ['regular', 'medium', 'bold', 'italic']) {
      font.addFont(rootBundle.load('assets/fonts/roboto-$name.ttf'));
    }
    await font.load();
    await DemoMesh.load('assets/models/botanical-demo.glb');
    await DemoMesh.load('assets/models/botanical-preview.glb');
  });
  late Directory directory;
  setUp(() async {
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    directory = await Directory.systemTemp.createTemp('paloma-widget-');
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
          call,
        ) async {
          if (call.method == 'getVoices') {
            return [
              {
                'name': 'offline-test',
                'locale': 'en-US',
                'network_required': 'false',
              },
            ];
          }
          return 1;
        });
  });
  tearDown(() async {
    binding.platformDispatcher.clearAccessibilityFeaturesTestValue();
    await directory.delete(recursive: true);
  });
  Future<AppState> app({bool welcomed = false}) async {
    final store = LocalStore(await SharedPreferences.getInstance(), directory);
    if (welcomed) await store.setWelcomed();
    return AppState(store);
  }

  testWidgets('Library 3D demo rotates, zooms and resets without a WebView', (
    tester,
  ) async {
    final state = await app(welcomed: true);
    state.showLibrary();
    await tester.pumpWidget(PalomaApp(app: state, recoverPicker: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lagundi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3D View'));
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pumpAndSettle();
    final viewport = find.byKey(const ValueKey('native-demo-model'));
    DemoMeshPainter painter() =>
        tester.widget<CustomPaint>(viewport).painter! as DemoMeshPainter;
    expect(viewport, findsOneWidget);
    expect(find.text('The model could not load'), findsNothing);
    final initialYaw = painter().yaw;
    await tester.drag(viewport, const Offset(70, 20));
    await tester.pumpAndSettle();
    expect(painter().yaw, isNot(initialYaw));
    final initialZoom = painter().zoom;
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    expect(painter().zoom, greaterThan(initialZoom));
    await tester.tap(find.byTooltip('Reset View'));
    await tester.pumpAndSettle();
    expect(painter().yaw, initialYaw);
    expect(painter().zoom, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Library uses compact 3D entries and opens the combined plant page',
    (tester) async {
      final state = await app(welcomed: true);
      state.showLibrary();
      await tester.pumpWidget(PalomaApp(app: state, recoverPicker: false));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(LibraryScreen),
          matching: find.byType(PlantPhoto),
        ),
        findsNothing,
      );
      expect(find.byType(PlantModelThumbnail), findsNWidgets(3));
      expect(find.byType(FloatingAssistant), findsNothing);
      expect(find.text('View in 3D'), findsNothing);
      expect(find.byKey(const ValueKey('preview-Lagundi')), findsOneWidget);
      await tester.tap(find.text('Lagundi'));
      await tester.pumpAndSettle();
      expect(find.byType(PlantPhoto), findsNothing);
      expect(find.text('3D View'), findsOneWidget);
      expect(find.text('About this plant'), findsOneWidget);
      expect(find.text('Preparation Guide'), findsOneWidget);
      expect(find.byTooltip('Play voice guide').hitTestable(), findsOneWidget);
      expect(find.byType(FloatingAssistant).hitTestable(), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('3D View')).dy,
        lessThan(tester.getTopLeft(find.text('Lagundi')).dy),
      );
      await tester.tap(find.byType(FloatingAssistant));
      await tester.pumpAndSettle();
      expect(find.text('Lagundi • plant context'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Library geometry rotates automatically and pauses offscreen, in background and for reduced motion',
    (tester) async {
      binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      addTearDown(() {
        if (binding.lifecycleState == AppLifecycleState.paused) {
          binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        }
        if (binding.lifecycleState == AppLifecycleState.hidden) {
          binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        }
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      });
      final state = await app(welcomed: true);
      state.showLibrary();
      await tester.pumpWidget(PalomaApp(app: state, recoverPicker: false));
      await tester.pump(const Duration(milliseconds: 200));
      final preview = find.byKey(const ValueKey('preview-Lagundi'));
      final thumbnail = tester.widget<PlantModelThumbnail>(
        find.byType(PlantModelThumbnail).first,
      );
      final angle =
          (tester.widget<CustomPaint>(preview).painter! as DemoMeshPainter).yaw;
      await tester.pump(const Duration(seconds: 1));
      expect(
        (tester.widget<CustomPaint>(preview).painter! as DemoMeshPainter).yaw,
        isNot(angle),
      );
      expect(
        find.descendant(
          of: find.byType(PlantModelThumbnail),
          matching: find.byType(Icon),
        ),
        findsNothing,
      );
      await tester.tap(find.text('Home'));
      await tester.pump(const Duration(milliseconds: 300));
      final hiddenAngle = thumbnail.rotation.value;
      await tester.pump(const Duration(seconds: 1));
      expect(thumbnail.rotation.value, hiddenAngle);
      await tester.tap(find.text('Library'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Lagundi'));
      await tester.pump(const Duration(milliseconds: 400));
      final coveredAngle = thumbnail.rotation.value;
      await tester.pump(const Duration(seconds: 1));
      expect(thumbnail.rotation.value, coveredAngle);
      await tester.pageBack();
      await tester.pump(const Duration(milliseconds: 400));
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      final backgroundAngle = thumbnail.rotation.value;
      await tester.pump(const Duration(seconds: 1));
      expect(thumbnail.rotation.value, backgroundAngle);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 300));
      expect(thumbnail.rotation.value, isNot(backgroundAngle));
      binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump(const Duration(milliseconds: 200));
      final stillAngle = thumbnail.rotation.value;
      await tester.pump(const Duration(seconds: 1));
      expect(thumbnail.rotation.value, stillAngle);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Plant page keeps voice controls and robot accessible with larger text',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final state = await app(welcomed: true);
      state.showLibrary();
      await tester.pumpWidget(PalomaApp(app: state, recoverPicker: false));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lagundi'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Play voice guide').hitTestable(), findsOneWidget);
      expect(find.byType(FloatingAssistant).hitTestable(), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Listen to Guide'),
        120,
        scrollable: find
            .descendant(
              of: find.byKey(const PageStorageKey('plant-detail-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Save Lagundi'));
      await tester.pumpAndSettle();
      expect(state.bookmarks, contains('lagundi'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Guide language picker translates text and explains missing audio on a small phone',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final state = await app(welcomed: true);
      state.showLibrary();
      await tester.pumpWidget(PalomaApp(app: state, recoverPicker: false));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lagundi'));
      await tester.pumpAndSettle();
      for (final option in ['Tagalog', 'Cebuano']) {
        await tester.tap(find.byTooltip('Choose guide language'));
        await tester.pumpAndSettle();
        expect(find.text('English'), findsOneWidget);
        expect(find.text('Tagalog'), findsOneWidget);
        expect(find.text('Cebuano'), findsOneWidget);
        await tester.ensureVisible(find.text(option));
        await tester.tap(find.text(option));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('No offline $option voice is available'),
          findsOneWidget,
        );
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.text('$option guide'), findsOneWidget);
        expect(state.store.speechLanguage, option == 'Tagalog' ? 'fil' : 'ceb');
        final heading = option == 'Tagalog'
            ? 'Tiyakin ang pagkakakilanlan ng halaman'
            : 'Siguroha ang pagkaila sa tanom';
        expect(find.text(heading), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('Floating robot opens assistant and supports sending a message', (
    tester,
  ) async {
    final state = await app(welcomed: true);
    await tester.pumpWidget(PalomaApp(app: state, recoverPicker: false));
    await tester.pumpAndSettle();
    expect(find.byType(FloatingAssistant).hitTestable(), findsOneWidget);
    await tester.tap(find.byType(FloatingAssistant));
    await tester.pumpAndSettle();
    expect(find.textContaining('Demo assistant'), findsOneWidget);
    expect(find.byType(RobotAvatar), findsOneWidget);
    await tester.enterText(
      find.byType(TextField),
      'What precautions are listed?',
    );
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(find.text('What precautions are listed?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Robot floats and respects reduced motion', (tester) async {
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          floatingActionButton: FloatingAssistant(onPressed: () {}),
        ),
      ),
    );
    final start = tester.getTopLeft(find.byType(RobotAvatar)).dy;
    await tester.pump(const Duration(milliseconds: 650));
    expect(tester.getTopLeft(find.byType(RobotAvatar)).dy, lessThan(start));
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pumpAndSettle();
    final resting = tester.getTopLeft(find.byType(RobotAvatar));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getTopLeft(find.byType(RobotAvatar)), resting);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Welcome starts Home and tabs preserve library search', (
    tester,
  ) async {
    final state = await app();
    await tester.pumpWidget(PalomaApp(app: state, recoverPicker: false));
    await tester.pumpAndSettle();
    expect(find.text('Discover herbal plants.'), findsOneWidget);
    expect(find.text('Explore Plant Library'), findsNothing);
    await tester.ensureVisible(find.text('Get Started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    expect(find.text('What plant did you find today?'), findsOneWidget);
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'VITEX');
    await tester.pumpAndSettle();
    expect(find.text('Lagundi'), findsOneWidget);
    expect(find.text('Sambong'), findsNothing);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('VITEX'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'no-such-plant');
    await tester.pumpAndSettle();
    expect(find.text('No plants found'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Welcome Screen'),
      250,
      scrollable: find
          .descendant(
            of: find.byKey(const PageStorageKey('settings-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Welcome Screen'));
    await tester.pumpAndSettle();
    expect(find.text('Discover herbal plants.'), findsOneWidget);
    expect(state.welcomed, isTrue);
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    expect(find.text('What plant did you find today?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Welcome starts Home, then library bookmarks work', (
    tester,
  ) async {
    final state = await app();
    await tester.pumpWidget(PalomaApp(app: state, recoverPicker: false));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Get Started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Plant Library'), findsOneWidget);
    await tester.tap(find.byTooltip('Save Lagundi'));
    await tester.pumpAndSettle();
    expect(state.bookmarks, contains('lagundi'));
    await tester.tap(find.text('Saved plants'));
    await tester.pumpAndSettle();
    expect(find.text('Lagundi'), findsOneWidget);
    expect(find.text('Sambong'), findsNothing);
    await tester.tap(find.byTooltip('Unsave Lagundi'));
    await tester.pumpAndSettle();
    expect(find.text('Your little plant collection'), findsOneWidget);
  });
  testWidgets('Plant preparation sends exact step context to assistant', (
    tester,
  ) async {
    final state = await app(welcomed: true);
    state.showLibrary();
    await tester.pumpWidget(PalomaApp(app: state, recoverPicker: false));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lagundi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lagundi'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(PlantCatalog.steps.first.title));
    await tester.pumpAndSettle();
    await tester.tap(find.text(PlantCatalog.steps.first.title));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ask about this step').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ask about this step').first);
    await tester.pumpAndSettle();
    expect(find.text('Lagundi • Step 1'), findsOneWidget);
    await tester.ensureVisible(
      find.text('Can you explain this step more simply?'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Can you explain this step more simply?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('In simpler terms:'), findsOneWidget);
    expect(find.textContaining(PlantCatalog.steps.first.text), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Small phone and enlarged text keep scan actions visible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.resetViewInsets);
    final state = await app(welcomed: true);
    await tester.pumpWidget(PalomaApp(app: state, recoverPicker: false));
    await tester.pumpAndSettle();
    expect(find.text('Take a Photo').hitTestable(), findsOneWidget);
    expect(find.text('Choose from Gallery').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 480);
    await tester.pumpAndSettle();
    expect(find.byType(FloatingAssistant), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Welcome button stays visible on a small phone with larger text',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2;
      tester.view.padding = const FakeViewPadding(top: 48, bottom: 48);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final state = await app();
      await tester.pumpWidget(PalomaApp(app: state, recoverPicker: false));
      await tester.pumpAndSettle();
      expect(find.text('Get Started').hitTestable(), findsOneWidget);
      expect(
        tester.getRect(find.byType(FilledButton)).bottom,
        lessThanOrEqualTo(616),
      );
      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();
      expect(find.text('What plant did you find today?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
