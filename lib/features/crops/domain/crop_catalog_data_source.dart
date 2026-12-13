import '../../../shared/models/crop.dart';

abstract interface class CropCatalogDataSource {
  Future<List<Crop>> loadCrops();
}
