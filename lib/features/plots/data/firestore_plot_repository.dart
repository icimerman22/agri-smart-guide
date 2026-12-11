import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/plot_model.dart';
import '../domain/plot_repository.dart';

class FirestorePlotRepository implements PlotRepository {
  FirestorePlotRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<List<Plot>> watchPlots(String ownerId) {
    return _firestore
        .collection('parcels')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return Plot.fromMap(doc.id, doc.data());
          }).toList();
        });
  }

  @override
  Future<void> addPlot(Plot plot) async {
    await _firestore.collection('parcels').add(plot.toMap());
  }

  @override
  Future<void> updatePlot(Plot plot) async {
    await _firestore.collection('parcels').doc(plot.id).update(plot.toMap());
  }

  @override
  Future<void> deletePlot(String plotId) async {
    await _firestore.collection('parcels').doc(plotId).delete();
  }
}
