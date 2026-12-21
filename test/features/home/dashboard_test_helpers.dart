import 'package:agri_smart_guide/features/harvest/domain/harvest_repository.dart';
import 'package:agri_smart_guide/features/plantings/domain/planting_repository.dart';
import 'package:agri_smart_guide/shared/models/farm_task.dart';
import 'package:agri_smart_guide/shared/models/harvest.dart';
import 'package:agri_smart_guide/shared/models/planting.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

Timestamp ts(DateTime date) => Timestamp.fromDate(date);

Planting planting(
  String id, {
  String cropId = 'tomato',
  String status = 'active',
  String stage = 'planted',
  DateTime? plantedAt,
}) {
  final at = ts(plantedAt ?? DateTime(2026, 12, 1));
  return Planting(
    id: id,
    ownerId: 'alice',
    parcelId: 'p1',
    cropId: cropId,
    plantedAt: at,
    expectedHarvestAt: at,
    stage: stage,
    status: status,
    seasonYear: 2026,
    createdAt: at,
    updatedAt: at,
  );
}

Harvest harvest(
  String id, {
  required String plantingId,
  required DateTime at,
  double kg = 10,
}) => Harvest(
  id: id,
  ownerId: 'alice',
  parcelId: 'p1',
  plantingId: plantingId,
  harvestedAt: ts(at),
  quantityKg: kg,
  areaHaAtHarvest: 1,
  note: '',
  createdAt: ts(at),
);

FarmTask task(
  String id, {
  required DateTime due,
  String? title,
  bool completed = false,
  DateTime? completedAt,
}) => FarmTask(
  id: id,
  ownerId: 'alice',
  title: title ?? 'Zadatak $id',
  description: '',
  type: 'general',
  dueAt: ts(DateTime.utc(due.year, due.month, due.day)),
  priority: 'normal',
  status: completed ? FarmTask.completedStatus : FarmTask.pendingStatus,
  completedAt: completedAt == null ? null : ts(completedAt),
  createdAt: ts(due),
  updatedAt: ts(due),
);

/// Sadnje iz memorije; [fail] tjera tok u grešku.
class FakePlantings implements PlantingRepository {
  FakePlantings([this.items = const [], this.fail = false]);
  final List<Planting> items;
  bool fail;

  @override
  Stream<List<Planting>> watchPlantings(String ownerId) =>
      fail ? Stream.error(StateError('offline')) : Stream.value(items);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class FakeHarvests implements HarvestRepository {
  FakeHarvests([this.items = const [], this.fail = false]);
  final List<Harvest> items;
  bool fail;

  @override
  Stream<List<Harvest>> watchHarvests(String ownerId) =>
      fail ? Stream.error(StateError('offline')) : Stream.value(items);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
