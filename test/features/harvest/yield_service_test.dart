
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agri_smart_guide/shared/models/harvest.dart';
import 'package:agri_smart_guide/shared/models/planting.dart';
import 'package:agri_smart_guide/features/harvest/domain/yield_service.dart';
import 'package:agri_smart_guide/features/harvest/domain/harvest_form_validator.dart';

Harvest createHarvest({
  required String id,
  required double quantityKg,
  String ownerId = 'user1',
  String parcelId = 'parcel1',
  String plantingId = 'planting1',
  double areaHa = 2,
  DateTime? date,
}) {
  final timestamp = Timestamp.fromDate(
    date ?? DateTime(2026, 6, 15),
  );

  return Harvest(
    id: id,
    ownerId: ownerId,
    parcelId: parcelId,
    plantingId: plantingId,
    harvestedAt: timestamp,
    quantityKg: quantityKg,
    areaHaAtHarvest: areaHa,
    note: '',
    createdAt: timestamp,
  );
}

Planting createPlanting({
  String id = 'planting1',
  String parcelId = 'parcel1',
  String cropId = 'crop1',
}) {
  final timestamp = Timestamp.fromDate(
    DateTime(2026, 4, 1),
  );

  return Planting(
    id: id,
    ownerId: 'user1',
    parcelId: parcelId,
    cropId: cropId,
    plantedAt: timestamp,
    expectedHarvestAt: timestamp,
    stage: 'harvest_ready',
    status: 'completed',
    seasonYear: 2026,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}

void main() {
  const service = YieldService();

  final from = DateTime(2026, 1, 1);
  final to = DateTime(2026, 12, 31);

  group('YieldService', () {
    test('Zbraja količine unesene u kilogramima i tonama', () {
      final kilograms = HarvestFormValidator.toKilograms(
        '500',
        HarvestQuantityUnit.kg,
      )!;

      final tonnes = HarvestFormValidator.toKilograms(
        '1,5',
        HarvestQuantityUnit.t,
      )!;

      final result = service.calculate(
        harvests: [
          createHarvest(id: 'h1', quantityKg: kilograms),
          createHarvest(id: 'h2', quantityKg: tonnes),
        ],
        plantings: [createPlanting()],
        ownerId: 'user1',
        from: from,
        to: to,
      );

      expect(result.totalQuantityKg, 2000);
      expect(result.totalQuantityTonnes, 2);
    });

    test('Računa prinos bez ponavljanja površine parcele', () {
      final result = service.calculate(
        harvests: [
          createHarvest(id: 'h1', quantityKg: 3000),
          createHarvest(id: 'h2', quantityKg: 5000),
        ],
        plantings: [createPlanting()],
        ownerId: 'user1',
        from: from,
        to: to,
      );

      final summary = result.byParcel.single;

      expect(summary.totalQuantityKg, 8000);
      expect(summary.areaHa, 2);
      expect(summary.yieldTonnesPerHa, 4);
    });

    test('Grupira berbe po kulturama i parcelama', () {
      final result = service.calculate(
        harvests: [
          createHarvest(
            id: 'h1',
            quantityKg: 3000,
          ),
          createHarvest(
            id: 'h2',
            parcelId: 'parcel2',
            plantingId: 'planting2',
            quantityKg: 2000,
            areaHa: 1,
          ),
          createHarvest(
            id: 'h3',
            plantingId: 'planting3',
            quantityKg: 1000,
          ),
        ],
        plantings: [
          createPlanting(),
          createPlanting(
            id: 'planting2',
            parcelId: 'parcel2',
          ),
          createPlanting(
            id: 'planting3',
            cropId: 'crop2',
          ),
        ],
        ownerId: 'user1',
        from: from,
        to: to,
      );

      expect(result.byCrop.length, 2);
      expect(result.byParcel.length, 2);
      expect(result.byCropAndParcel.length, 3);

      final crop = result.byCrop.firstWhere(
            (item) => item.cropId == 'crop1',
      );

      final parcel = result.byParcel.firstWhere(
            (item) => item.parcelId == 'parcel1',
      );

      expect(crop.totalQuantityKg, 5000);
      expect(parcel.totalQuantityKg, 4000);
      expect(result.totalQuantityKg, 6000);
    });

    test('Filtrira berbe prema odabranom razdoblju', () {
      final result = service.calculate(
        harvests: [
          createHarvest(
            id: 'h1',
            quantityKg: 1000,
            date: DateTime(2025, 12, 31),
          ),
          createHarvest(
            id: 'h2',
            quantityKg: 2000,
            date: DateTime(2026, 1, 1),
          ),
          createHarvest(
            id: 'h3',
            quantityKg: 3000,
            date: DateTime(2026, 12, 31, 23, 59),
          ),
          createHarvest(
            id: 'h4',
            quantityKg: 4000,
            date: DateTime(2027, 1, 1),
          ),
        ],
        plantings: [createPlanting()],
        ownerId: 'user1',
        from: from,
        to: to,
      );

      expect(result.totalQuantityKg, 5000);
    });

    test('Ne računa prinos kada površina nije unesena', () {
      final result = service.calculate(
        harvests: [
          createHarvest(
            id: 'h1',
            quantityKg: 2000,
            areaHa: 0,
          ),
        ],
        plantings: [createPlanting()],
        ownerId: 'user1',
        from: from,
        to: to,
      );

      final summary = result.byParcel.single;

      expect(summary.totalQuantityKg, 2000);
      expect(summary.yieldTonnesPerHa, isNull);
      expect(summary.hasArea, isFalse);
    });

    test('Vraća prazan pregled ako nema berbi', () {
      final result = service.calculate(
        harvests: [],
        plantings: [],
        ownerId: 'user1',
        from: from,
        to: to,
      );

      expect(result.isEmpty, isTrue);
      expect(result.totalQuantityKg, 0);
      expect(result.byCrop, isEmpty);
      expect(result.byParcel, isEmpty);
      expect(result.byCropAndParcel, isEmpty);
    });

    test('Ne uključuje berbe drugih korisnika', () {
      final result = service.calculate(
        harvests: [
          createHarvest(id: 'h1', quantityKg: 2000),
          createHarvest(
            id: 'h2',
            ownerId: 'user2',
            quantityKg: 5000,
          ),
        ],
        plantings: [createPlanting()],
        ownerId: 'user1',
        from: from,
        to: to,
      );

      expect(result.totalQuantityKg, 2000);
    });

    test('Koristi površinu iz najnovije berbe', () {
      final result = service.calculate(
        harvests: [
          createHarvest(
            id: 'h1',
            quantityKg: 2000,
            areaHa: 2,
            date: DateTime(2026, 6, 1),
          ),
          createHarvest(
            id: 'h2',
            quantityKg: 4000,
            areaHa: 3,
            date: DateTime(2026, 6, 15),
          ),
        ],
        plantings: [createPlanting()],
        ownerId: 'user1',
        from: from,
        to: to,
      );

      expect(result.byParcel.single.areaHa, 3);
      expect(result.byParcel.single.yieldTonnesPerHa, 2);
    });

    test('Zadržava količinu ako sadnja nije pronađena', () {
      final result = service.calculate(
        harvests: [
          createHarvest(id: 'h1', quantityKg: 1500),
        ],
        plantings: [],
        ownerId: 'user1',
        from: from,
        to: to,
      );

      expect(result.totalQuantityKg, 1500);
      expect(result.byCrop.single.cropId, isNull);
      expect(result.byParcel.single.totalQuantityKg, 1500);
    });

    test('Odbija neispravno razdoblje', () {
      expect(
            () => service.calculate(
          harvests: [],
          plantings: [],
          ownerId: 'user1',
          from: DateTime(2026, 12, 31),
          to: DateTime(2026, 1, 1),
        ),
        throwsArgumentError,
      );
    });
  });
}
