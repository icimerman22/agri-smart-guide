import 'package:agri_smart_guide/features/plots/data/firestore_plot_repository.dart';
import 'package:agri_smart_guide/features/plots/domain/plot_model.dart';
import 'package:agri_smart_guide/features/plots/presentation/plot_detail_screen.dart';
import 'package:agri_smart_guide/features/soil/data/firestore_soil_repository.dart';
import 'package:agri_smart_guide/features/soil/domain/soil_repository.dart';
import 'package:agri_smart_guide/features/soil/domain/recommendations/soil_recommendation.dart';
import 'package:agri_smart_guide/features/soil/presentation/soil_recommendation_keys.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_auth_service.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late DateTime currentTime;
  late SoilRepository soilRepository;

  final plot = Plot(
    id: 'parcel-1',
    ownerId: 'user-1',
    name: 'Moja parcela',
    areaHa: 2,
    soilType: 'Ilovača',
    locationName: 'Varaždin',
    coordinates: const GeoPoint(46.3, 16.3),
    createdAt: Timestamp.fromDate(DateTime(2026, 11, 1)),
    updatedAt: Timestamp.fromDate(DateTime(2026, 11, 1)),
  );

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    currentTime = DateTime(2026, 12, 1, 10);
    soilRepository = FirestoreSoilRepository(
      firestore: firestore,
      clock: () => currentTime,
    );
    await firestore.collection('parcels').doc(plot.id).set({
      'ownerId': plot.ownerId,
      'name': plot.name,
    });
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360 * 3, 800 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: PlotDetailScreen(
          plot: plot,
          authService: FakeAuthService(),
          plotRepository: FirestorePlotRepository(firestore: firestore),
          soilRepository: soilRepository,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('parcela bez mjerenja prikazuje poruku za unos', (tester) async {
    await pumpScreen(tester);

    expect(find.byKey(SoilRecommendationKeys.empty), findsOneWidget);
  });

  testWidgets('prikazuje preporuke iz zadnjeg mjerenja parcele', (
    tester,
  ) async {
    await soilRepository.addRecord(
      ownerId: 'user-1',
      parcelId: 'parcel-1',
      ph: 7,
      moisturePercent: 40,
    );
    currentTime = DateTime(2026, 12, 4, 10);
    await soilRepository.addRecord(
      ownerId: 'user-1',
      parcelId: 'parcel-1',
      ph: 5.2,
      moisturePercent: 12,
    );

    await pumpScreen(tester);
    await tester.scrollUntilVisible(
      find.byKey(
        SoilRecommendationKeys.item(SoilRecommendationType.fertilization),
      ),
      200,
    );

    expect(find.text('Mjerenje od 04.12.2026'), findsOneWidget);
    expect(find.text('Vlažnost tla 12 % je ispod 20 %.'), findsOneWidget);
    expect(find.text('pH 5,2 je 5,5 ili niži.'), findsOneWidget);
  });

  testWidgets('preporuke se osvježe nakon novog mjerenja', (tester) async {
    await pumpScreen(tester);
    expect(find.byKey(SoilRecommendationKeys.empty), findsOneWidget);

    await soilRepository.addRecord(
      ownerId: 'user-1',
      parcelId: 'parcel-1',
      ph: 6.5,
      moisturePercent: 35,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(SoilRecommendationKeys.empty), findsNothing);
    expect(find.text('Navodnjavanje nije potrebno.'), findsOneWidget);
  });
}
