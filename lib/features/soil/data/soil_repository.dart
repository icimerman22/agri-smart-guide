
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/soil_record.dart';

class SoilException implements Exception {
  const SoilException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SoilRepository {
  SoilRepository({
    FirebaseFirestore? firestore,
    DateTime Function()? clock,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _clock = clock ?? DateTime.now;

  final FirebaseFirestore _firestore;
  final DateTime Function() _clock;

  void _validateValues(double ph, double moisturePercent) {
    if (!ph.isFinite || ph < 0 || ph > 14) {
      throw const SoilException(
        'pH vrijednost mora biti između 0 i 14.',
      );
    }

    if (!moisturePercent.isFinite ||
        moisturePercent < 0 ||
        moisturePercent > 100) {
      throw const SoilException(
        'Vlažnost tla mora biti između 0 i 100 %.',
      );
    }
  }

  Stream<List<SoilRecord>> watchRecords(String ownerId) {
    return _firestore
        .collection('soil_records')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) {
      final records = snapshot.docs
          .map(SoilRecord.fromFirestore)
          .toList();

      records.sort(
            (a, b) => b.measuredAt.compareTo(a.measuredAt),
      );

      return records;
    });
  }

  Stream<SoilRecord?> watchLatestRecord({
    required String ownerId,
    required String parcelId,
  }) {
    return _firestore
        .collection('soil_records')
        .where('ownerId', isEqualTo: ownerId)
        .where('parcelId', isEqualTo: parcelId)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;

      return snapshot.docs
          .map(SoilRecord.fromFirestore)
          .reduce(
            (latest, record) =>
                record.measuredAt.compareTo(latest.measuredAt) > 0
                    ? record
                    : latest,
          );
    });
  }

  Future<String> addRecord({
    required String ownerId,
    required String parcelId,
    required double ph,
    required double moisturePercent,
  }) async {
    _validateValues(ph, moisturePercent);

    final parcelRef = _firestore
        .collection('parcels')
        .doc(parcelId);

    final recordRef = _firestore
        .collection('soil_records')
        .doc();

    final now = Timestamp.fromDate(_clock());

    await _firestore.runTransaction((transaction) async {
      final parcelSnapshot =
      await transaction.get(parcelRef);

      final parcel = parcelSnapshot.data();

      if (!parcelSnapshot.exists || parcel == null) {
        throw const SoilException(
          'Odabrana parcela ne postoji.',
        );
      }

      if (parcel['ownerId'] != ownerId) {
        throw const SoilException(
          'Podatke o tlu možete unositi samo '
              'za vlastitu parcelu.',
        );
      }

      transaction.set(recordRef, {
        'ownerId': ownerId,
        'parcelId': parcelId,
        'ph': ph,
        'moisturePercent': moisturePercent,
        'measuredAt': now,
        'createdAt': now,
        'updatedAt': now,
      });
    });

    return recordRef.id;
  }

  Future<void> updateRecord({
    required String ownerId,
    required String recordId,
    required String parcelId,
    required double ph,
    required double moisturePercent,
  }) async {
    _validateValues(ph, moisturePercent);

    final recordRef = _firestore
        .collection('soil_records')
        .doc(recordId);

    final parcelRef = _firestore
        .collection('parcels')
        .doc(parcelId);

    final now = Timestamp.fromDate(_clock());

    await _firestore.runTransaction((transaction) async {
      final recordSnapshot =
      await transaction.get(recordRef);

      final parcelSnapshot =
      await transaction.get(parcelRef);

      final record = recordSnapshot.data();
      final parcel = parcelSnapshot.data();

      if (!recordSnapshot.exists || record == null) {
        throw const SoilException(
          'Odabrano mjerenje više ne postoji.',
        );
      }

      if (record['ownerId'] != ownerId) {
        throw const SoilException(
          'Možete uređivati samo vlastita mjerenja.',
        );
      }

      if (!parcelSnapshot.exists || parcel == null) {
        throw const SoilException(
          'Odabrana parcela ne postoji.',
        );
      }

      if (parcel['ownerId'] != ownerId) {
        throw const SoilException(
          'Mjerenje možete povezati samo '
              's vlastitom parcelom.',
        );
      }

      transaction.update(recordRef, {
        'parcelId': parcelId,
        'ph': ph,
        'moisturePercent': moisturePercent,
        'updatedAt': now,
      });
    });
  }
}
