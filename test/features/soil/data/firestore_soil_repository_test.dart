import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:agri_smart_guide/features/soil/data/firestore_soil_repository.dart';
import 'package:agri_smart_guide/features/soil/domain/soil_repository.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late SoilRepository repository;
  late DateTime currentTime;

  setUp(() async {
    firestore = FakeFirebaseFirestore();

    currentTime = DateTime.utc(2026, 12, 1, 10);

    repository = FirestoreSoilRepository(
      firestore: firestore,
      clock: () => currentTime,
    );

    await firestore.collection('parcels').doc('parcel-1').set({
      'ownerId': 'user-1',
      'name': 'Moja parcela',
    });
  });

  group('SoilRepository - spremanje', () {
    test('sprema pH i vlaznost u Firestore', () async {
      final recordId = await repository.addRecord(
        ownerId: 'user-1',
        parcelId: 'parcel-1',
        ph: 6.5,
        moisturePercent: 45,
      );

      final document = await firestore
          .collection('soil_records')
          .doc(recordId)
          .get();

      expect(document.exists, isTrue);

      final data = document.data()!;

      expect(data['ownerId'], 'user-1');
      expect(data['parcelId'], 'parcel-1');
      expect(data['ph'], 6.5);
      expect(data['moisturePercent'], 45);

      expect(data['measuredAt'], isA<Timestamp>());
      expect(data['createdAt'], isA<Timestamp>());
      expect(data['updatedAt'], isA<Timestamp>());
    });

    test('prihvaca granicne pH vrijednosti', () async {
      for (final ph in [0.0, 14.0]) {
        final id = await repository.addRecord(
          ownerId: 'user-1',
          parcelId: 'parcel-1',
          ph: ph,
          moisturePercent: 50,
        );

        final document = await firestore
            .collection('soil_records')
            .doc(id)
            .get();

        expect(document.data()!['ph'], ph);
      }
    });

    test('odbija neispravnu pH vrijednost', () async {
      final invalidValues = [
        -1.0,
        14.5,
        double.nan,
        double.infinity,
      ];

      for (final ph in invalidValues) {
        await expectLater(
          repository.addRecord(
            ownerId: 'user-1',
            parcelId: 'parcel-1',
            ph: ph,
            moisturePercent: 45,
          ),
          throwsA(isA<SoilException>()),
        );
      }
    });

    test('odbija neispravnu vlaznost', () async {
      final invalidValues = [
        -1.0,
        101.0,
        double.nan,
        double.infinity,
      ];

      for (final moisture in invalidValues) {
        await expectLater(
          repository.addRecord(
            ownerId: 'user-1',
            parcelId: 'parcel-1',
            ph: 6.5,
            moisturePercent: moisture,
          ),
          throwsA(isA<SoilException>()),
        );
      }
    });

    test('ne dopusta spremanje na nepostojecu parcelu',
            () async {
          await expectLater(
            repository.addRecord(
              ownerId: 'user-1',
              parcelId: 'nepostojeca-parcela',
              ph: 6.5,
              moisturePercent: 45,
            ),
            throwsA(isA<SoilException>()),
          );
        });

    test('ne dopusta spremanje na tudu parcelu', () async {
      await firestore
          .collection('parcels')
          .doc('foreign-parcel')
          .set({
        'ownerId': 'user-2',
        'name': 'Tuda parcela',
      });

      await expectLater(
        repository.addRecord(
          ownerId: 'user-1',
          parcelId: 'foreign-parcel',
          ph: 6.5,
          moisturePercent: 45,
        ),
        throwsA(isA<SoilException>()),
      );
    });
  });

  group('SoilRepository - pregled', () {
    test('vraca samo mjerenja odabranog korisnika',
            () async {
          await repository.addRecord(
            ownerId: 'user-1',
            parcelId: 'parcel-1',
            ph: 6.5,
            moisturePercent: 45,
          );

          await firestore
              .collection('parcels')
              .doc('parcel-2')
              .set({
            'ownerId': 'user-2',
            'name': 'Druga parcela',
          });

          await repository.addRecord(
            ownerId: 'user-2',
            parcelId: 'parcel-2',
            ph: 7,
            moisturePercent: 60,
          );

          final records =
          await repository.watchRecords('user-1').first;

          expect(records, hasLength(1));
          expect(records.first.ownerId, 'user-1');
          expect(records.first.ph, 6.5);
        });

    test('prikazuje najnovija mjerenja prva', () async {
      final firstId = await repository.addRecord(
        ownerId: 'user-1',
        parcelId: 'parcel-1',
        ph: 6,
        moisturePercent: 40,
      );

      currentTime = currentTime.add(
        const Duration(days: 1),
      );

      final secondId = await repository.addRecord(
        ownerId: 'user-1',
        parcelId: 'parcel-1',
        ph: 7,
        moisturePercent: 50,
      );

      final records =
      await repository.watchRecords('user-1').first;

      expect(records, hasLength(2));
      expect(records[0].id, secondId);
      expect(records[1].id, firstId);
    });
  });

  group('SoilRepository - zadnje mjerenje parcele', () {
    test('vraca null kad parcela nema mjerenja', () async {
      final latest = await repository
          .watchLatestRecord(ownerId: 'user-1', parcelId: 'parcel-1')
          .first;

      expect(latest, isNull);
    });

    test('vraca mjerenje s najnovijim datumom mjerenja', () async {
      await repository.addRecord(
        ownerId: 'user-1',
        parcelId: 'parcel-1',
        ph: 6,
        moisturePercent: 40,
      );

      currentTime = currentTime.add(const Duration(days: 2));

      final latestId = await repository.addRecord(
        ownerId: 'user-1',
        parcelId: 'parcel-1',
        ph: 7,
        moisturePercent: 25,
      );

      currentTime = currentTime.subtract(const Duration(days: 1));

      await repository.addRecord(
        ownerId: 'user-1',
        parcelId: 'parcel-1',
        ph: 6.5,
        moisturePercent: 30,
      );

      final latest = await repository
          .watchLatestRecord(ownerId: 'user-1', parcelId: 'parcel-1')
          .first;

      expect(latest!.id, latestId);
    });

    test('ne uzima mjerenja druge parcele ni drugog korisnika', () async {
      final ownId = await repository.addRecord(
        ownerId: 'user-1',
        parcelId: 'parcel-1',
        ph: 6,
        moisturePercent: 40,
      );

      currentTime = currentTime.add(const Duration(days: 1));

      await firestore.collection('parcels').doc('parcel-3').set({
        'ownerId': 'user-1',
        'name': 'Treca parcela',
      });
      await repository.addRecord(
        ownerId: 'user-1',
        parcelId: 'parcel-3',
        ph: 7,
        moisturePercent: 50,
      );

      await firestore.collection('soil_records').add({
        'ownerId': 'user-2',
        'parcelId': 'parcel-1',
        'ph': 5.0,
        'moisturePercent': 10.0,
        'measuredAt': Timestamp.fromDate(currentTime),
        'createdAt': Timestamp.fromDate(currentTime),
        'updatedAt': Timestamp.fromDate(currentTime),
      });

      final latest = await repository
          .watchLatestRecord(ownerId: 'user-1', parcelId: 'parcel-1')
          .first;

      expect(latest!.id, ownId);
    });
  });

  group('SoilRepository - uredivanje', () {
    test('azurira mjerenje bez promjene datuma nastanka',
            () async {
          final id = await repository.addRecord(
            ownerId: 'user-1',
            parcelId: 'parcel-1',
            ph: 6.5,
            moisturePercent: 45,
          );

          final before = (await firestore
              .collection('soil_records')
              .doc(id)
              .get())
              .data()!;

          final originalMeasuredAt =
          before['measuredAt'] as Timestamp;

          final originalCreatedAt =
          before['createdAt'] as Timestamp;

          currentTime = currentTime.add(
            const Duration(hours: 2),
          );

          await repository.updateRecord(
            ownerId: 'user-1',
            recordId: id,
            parcelId: 'parcel-1',
            ph: 7,
            moisturePercent: 55,
          );

          final after = (await firestore
              .collection('soil_records')
              .doc(id)
              .get())
              .data()!;

          expect(after['ph'], 7);
          expect(after['moisturePercent'], 55);
          expect(after['measuredAt'], originalMeasuredAt);
          expect(after['createdAt'], originalCreatedAt);

          expect(
            after['updatedAt'],
            Timestamp.fromDate(currentTime),
          );
        });

    test('ne dopusta uredivanje tudeg mjerenja',
            () async {
          final id = await repository.addRecord(
            ownerId: 'user-1',
            parcelId: 'parcel-1',
            ph: 6.5,
            moisturePercent: 45,
          );

          await expectLater(
            repository.updateRecord(
              ownerId: 'user-2',
              recordId: id,
              parcelId: 'parcel-1',
              ph: 7,
              moisturePercent: 55,
            ),
            throwsA(isA<SoilException>()),
          );
        });
  });
}
