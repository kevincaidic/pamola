import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paloma/app_state.dart';
import 'package:paloma/data/plant_catalog.dart';
import 'package:paloma/models/plant.dart';
import 'package:paloma/services/local_store.dart';
import 'package:paloma/services/plant_identification_service.dart';
import 'package:paloma/services/chat_service.dart';
import 'package:paloma/services/demo_mesh.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Native demo decodes real geometry and rejects damaged GLBs', () async {
    final bytes = await File('assets/models/botanical-demo.glb').readAsBytes();
    final mesh = DemoMesh.decode(ByteData.sublistView(bytes));
    expect(mesh.triangles.length, greaterThan(1000));
    expect(
      mesh.triangles.expand((t) => t.positions).every((v) => v.isFinite),
      isTrue,
    );
    expect(mesh.triangles.map((t) => t.color.join(',')).toSet(), hasLength(4));
    final previewBytes = await File(
      'assets/models/botanical-preview.glb',
    ).readAsBytes();
    final preview = DemoMesh.decode(ByteData.sublistView(previewBytes));
    expect(preview.triangles.length, inInclusiveRange(1, 1500));
    expect(preview.triangles.length, lessThan(mesh.triangles.length ~/ 5));
    expect(
      () => DemoMesh.decode(
        ByteData.sublistView(bytes.sublist(0, bytes.length - 4)),
      ),
      throwsFormatException,
    );
    final damaged = Uint8List.fromList(bytes);
    damaged[0] = 0;
    expect(
      () => DemoMesh.decode(ByteData.sublistView(damaged)),
      throwsFormatException,
    );
  });
  test('Catalog searches common/scientific names and saved plants', () {
    expect(PlantCatalog.search('vitex NEGUNDO').single.id, 'lagundi');
    expect(PlantCatalog.search('senna').single.id, 'akapulko');
    expect(PlantCatalog.search('unknown species'), isEmpty);
    expect(PlantCatalog.search('', saved: {'sambong'}).single.id, 'sambong');
  });
  test(
    'Demo has all outcomes, default unknown, no fabricated confidence',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'paloma-identification-',
      );
      final image = await File(
        '${directory.path}/test.jpg',
      ).writeAsString('not classified');
      try {
        final service = DemoPlantIdentificationService();
        final defaultResult = await service.identify(image);
        expect(defaultResult.status, IdentificationStatus.unknown);
        expect(defaultResult.plantId, isNull);
        for (final scenario in DemoScenario.values) {
          final result = await service.identify(image, scenario: scenario);
          expect(result.status.name, scenario.name);
          expect(result.isDemo, isTrue);
          expect(result.confidence, isNull);
          expect(result.message, contains('classifier not connected'));
        }
        await image.delete();
        await expectLater(
          service.identify(image),
          throwsA(isA<FileSystemException>()),
        );
      } finally {
        await directory.delete(recursive: true);
      }
    },
  );
  test(
    'Chat uses selected plant and exact preparation step, admits limits',
    () async {
      final plant = PlantCatalog.find('sambong')!;
      final step = plant.guide!.steps[1];
      final context = ChatContext(plant: plant, step: step);
      final chat = DemoChatService();
      final reply = await chat.reply('Explain this step simply', context, []);
      expect(reply, contains('Step 2'));
      expect(reply, contains(step.text));
      expect(
        await chat.reply('What precautions are listed?', context, []),
        plant.precautions.join('\n\n'),
      );
      expect(
        await chat.reply('Diagnose my symptoms', context, []),
        contains('unrestricted AI answers are not available'),
      );
    },
  );
  test(
    'History/bookmarks persist and deleting scan removes its private photo',
    () async {
      SharedPreferences.setMockInitialValues({});
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('flutter_tts'),
            (_) async => 1,
          );
      final directory = await Directory.systemTemp.createTemp(
        'paloma-history-',
      );
      final preferences = await SharedPreferences.getInstance();
      final app = AppState(LocalStore(preferences, directory));
      try {
        await app.toggleBookmark('lagundi');
        await File('${directory.path}/sample.png').writeAsString('fixture');
        final entry = await app.addScan(
          'sample.png',
          const IdentificationResult(
            status: IdentificationStatus.uncertain,
            isDemo: true,
          ),
        );
        final reopened = LocalStore(preferences, directory);
        expect(reopened.bookmarks, contains('lagundi'));
        expect(
          reopened.readHistory().single.result.status,
          IdentificationStatus.uncertain,
        );
        await app.deleteScan(entry);
        expect(await reopened.image('sample.png').exists(), isFalse);
        expect(reopened.readHistory(), isEmpty);
        expect(() => reopened.image('../outside.png'), throwsArgumentError);
      } finally {
        app.dispose();
        await directory.delete(recursive: true);
      }
    },
  );
  test(
    'Bundled GLB header and length match, sample content has no review/model claims',
    () async {
      final data = await File('assets/models/botanical-demo.glb').readAsBytes();
      final header = ByteData.sublistView(data);
      expect(header.getUint32(0, Endian.little), 0x46546c67);
      expect(header.getUint32(4, Endian.little), 2);
      expect(header.getUint32(8, Endian.little), data.length);
      for (final plant in PlantCatalog.plants) {
        expect(plant.guide!.isSample, isTrue);
        expect(plant.reviewDate, isNull);
        expect(plant.modelAsset, isNull);
        expect(plant.guide!.steps.map((s) => s.number), [1, 2, 3, 4]);
      }
    },
  );
  test('Native upgrade preserves scans and settings exactly once', () async {
    SharedPreferences.setMockInitialValues({});
    final directory = await Directory.systemTemp.createTemp('paloma-upgrade-');
    final old = await Directory('${directory.path}/native').create();
    final current = await Directory('${directory.path}/flutter').create();
    final photo = await File(
      '${old.path}/scan.jpg',
    ).writeAsString('saved photo');
    final channel = const MethodChannel('paloma/legacy_migration');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var calls = 0;
    messenger.setMockMethodCallHandler(channel, (_) async {
      calls++;
      return {
        'welcomed': true,
        'bookmarks': ['sambong'],
        'speed': 1.25,
        'voice': 'previous-voice',
        'photoRoot': old.path,
        'history': jsonEncode([
          {
            'id': 'original-scan',
            'image': photo.path,
            'time': 1700000000000,
            'status': 'RECOGNIZED',
            'plant': 'lagundi',
            'demo': true,
            'message': 'Original demo result',
          },
        ]),
      };
    });
    try {
      final store = LocalStore(await SharedPreferences.getInstance(), current);
      await store.migrateLegacy();
      expect(store.welcomed, isTrue);
      expect(store.bookmarks, contains('sambong'));
      expect(store.speed, 1.25);
      expect(store.voiceName, 'previous-voice');
      final scan = store.readHistory().single;
      expect(scan.id, 'original-scan');
      expect(scan.result.plantId, 'lagundi');
      expect(scan.result.isDemo, isTrue);
      expect(await store.image(scan.imageName).readAsString(), 'saved photo');
      await store.migrateLegacy();
      expect(calls, 1);
      expect(store.readHistory(), hasLength(1));
      expect(await photo.exists(), isTrue);
    } finally {
      messenger.setMockMethodCallHandler(channel, null);
      await directory.delete(recursive: true);
    }
  });
}
