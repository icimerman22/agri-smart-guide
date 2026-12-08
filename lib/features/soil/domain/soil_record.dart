
import 'package:cloud_firestore/cloud_firestore.dart';

class SoilRecord {
  const SoilRecord({
    required this.id,
    required this.ownerId,
    required this.parcelId,
    required this.ph,
    required this.moisturePercent,
    required this.measuredAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String parcelId;
  final double ph;
  final double moisturePercent;
  final Timestamp measuredAt;
  final Timestamp createdAt;
  final Timestamp updatedAt;

  factory SoilRecord.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> snapshot,
      ) {
    final data = snapshot.data();

    if (data == null) {
      throw StateError(
        'Mjerenje ne postoji: ${snapshot.id}',
      );
    }

    return SoilRecord(
      id: snapshot.id,
      ownerId: data['ownerId'] as String,
      parcelId: data['parcelId'] as String,
      ph: (data['ph'] as num).toDouble(),
      moisturePercent:
      (data['moisturePercent'] as num).toDouble(),
      measuredAt: data['measuredAt'] as Timestamp,
      createdAt: data['createdAt'] as Timestamp,
      updatedAt: data['updatedAt'] as Timestamp,
    );
  }
}
