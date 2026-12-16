import 'package:cloud_firestore/cloud_firestore.dart';


import '../../../shared/models/harvest.dart';
import '../domain/harvest_repository.dart';

class FirestoreHarvestRepository implements HarvestRepository {
  FirestoreHarvestRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference get _harvestsCollection =>
      _firestore.collection('harvests');

  @override
  Stream<List<Harvest>> watchHarvests(String ownerId) {
    return _harvestsCollection
        .where('ownerId', isEqualTo: ownerId)
        .orderBy('harvestedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
        final data = doc.data();
        if (data == null) {
          throw StateError('Document does not exist: ${doc.reference.path}');
        }
        return Harvest.fromMap(
          doc.id,
          data as Map<String, dynamic>,
        );
      }).toList(),
    );
  }



  @override
  Future<void> addHarvest(Harvest harvest) async {
    final docRef = harvest.id.isEmpty
        ? _harvestsCollection.doc()
        : _harvestsCollection.doc(harvest.id);

    final harvestToSave = harvest.copyWith(
      id: docRef.id,
      createdAt: Timestamp.now(),
    );

    await docRef.set(harvestToSave.toMap());
  }

  @override
  Future<void> updateHarvest(Harvest harvest) async {
    if (harvest.id.isEmpty) {
      throw ArgumentError('Harvest id cannot be empty when updating.');
    }

    await _harvestsCollection.doc(harvest.id).update({
      'parcelId': harvest.parcelId,
      'plantingId': harvest.plantingId,
      'harvestedAt': harvest.harvestedAt,
      'quantityKg': harvest.quantityKg,
      'areaHaAtHarvest': harvest.areaHaAtHarvest,
      'note': harvest.note,
    });
  }

  @override
  Future<void> deleteHarvest(String harvestId) async {
    if (harvestId.isEmpty) {
      throw ArgumentError('Harvest id cannot be empty when deleting.');
    }

    await _harvestsCollection.doc(harvestId).delete();
  }
}
