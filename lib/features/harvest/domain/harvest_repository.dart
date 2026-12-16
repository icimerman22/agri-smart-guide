import '../../../shared/models/harvest.dart';

abstract interface class HarvestRepository {
  Stream<List<Harvest>> watchHarvests(String ownerId);

  Future<void> addHarvest(Harvest harvest);

  Future<void> updateHarvest(Harvest harvest);

  Future<void> deleteHarvest(String harvestId);
}
