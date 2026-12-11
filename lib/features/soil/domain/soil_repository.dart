import 'soil_record.dart';

abstract interface class SoilRepository {
  Stream<List<SoilRecord>> watchRecords(String ownerId);

  Stream<SoilRecord?> watchLatestRecord({
    required String ownerId,
    required String parcelId,
  });

  Future<String> addRecord({
    required String ownerId,
    required String parcelId,
    required double ph,
    required double moisturePercent,
  });

  Future<void> updateRecord({
    required String ownerId,
    required String recordId,
    required String parcelId,
    required double ph,
    required double moisturePercent,
  });
}

class SoilException implements Exception {
  const SoilException(this.message);

  final String message;

  @override
  String toString() => message;
}
