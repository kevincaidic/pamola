import '../models/plant.dart';

class ModelAssetService {
  const ModelAssetService();
  String? referenceFor(Plant plant) => plant.modelAsset;
  String get demoAsset => 'assets/models/botanical-demo.glb';
}
