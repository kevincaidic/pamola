import 'dart:io';
import '../models/plant.dart';

abstract class PlantIdentificationService {
  bool get isDemo;
  Future<IdentificationResult> identify(
    File image, {
    DemoScenario scenario = DemoScenario.unknown,
  });
}

class DemoPlantIdentificationService implements PlantIdentificationService {
  @override
  bool get isDemo => true;
  @override
  Future<IdentificationResult> identify(
    File image, {
    DemoScenario scenario = DemoScenario.unknown,
  }) async {
    if (!await image.exists()) {
      throw const FileSystemException(
        'The selected photograph is unavailable.',
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 650));
    return IdentificationResult(
      status: IdentificationStatus.values.byName(scenario.name),
      plantId: scenario == DemoScenario.recognized ? 'lagundi' : null,
      isDemo: true,
      message: 'Demo result — classifier not connected',
    );
  }
}
