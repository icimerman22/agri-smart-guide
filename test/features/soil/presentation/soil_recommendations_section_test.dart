import 'package:agri_smart_guide/features/soil/domain/recommendations/soil_recommendation.dart';
import 'package:agri_smart_guide/features/soil/domain/soil_record.dart';
import 'package:agri_smart_guide/features/soil/presentation/soil_recommendation_keys.dart';
import 'package:agri_smart_guide/features/soil/presentation/soil_recommendations_section.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

SoilRecord record({double ph = 6.5, double moisturePercent = 25}) {
  final time = Timestamp.fromDate(DateTime(2026, 12, 3, 9));
  return SoilRecord(
    id: 'record-1',
    ownerId: 'user-1',
    parcelId: 'parcel-1',
    ph: ph,
    moisturePercent: moisturePercent,
    measuredAt: time,
    createdAt: time,
    updatedAt: time,
  );
}

Future<void> pumpSection(WidgetTester tester, SoilRecord? record) async {
  tester.view.physicalSize = const Size(360 * 3, 800 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ListView(children: [SoilRecommendationsSection(record: record)]),
      ),
    ),
  );
}

void main() {
  testWidgets('bez zapisa prikazuje poruku za unos mjerenja', (tester) async {
    await pumpSection(tester, null);

    expect(find.text('Preporuke za tlo'), findsOneWidget);
    expect(find.byKey(SoilRecommendationKeys.empty), findsOneWidget);
    expect(
      find.text(
        'Za ovu parcelu još nema podataka o tlu. '
        'Unesite mjerenje kako biste dobili preporuke.',
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(SoilRecommendationKeys.item(SoilRecommendationType.irrigation)),
      findsNothing,
    );
  });

  testWidgets('prikazuje datum mjerenja i obje preporuke', (tester) async {
    await pumpSection(tester, record(ph: 5.1, moisturePercent: 15));

    expect(find.text('Mjerenje od 03.12.2026'), findsOneWidget);

    final irrigation = find.byKey(
      SoilRecommendationKeys.item(SoilRecommendationType.irrigation),
    );
    expect(
      find.descendant(of: irrigation, matching: find.text('Navodnjavanje')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: irrigation, matching: find.text('Potrebno')),
      findsOneWidget,
    );
    expect(find.text('Navodnjavanje je potrebno.'), findsOneWidget);
    expect(find.text('Vlažnost tla 15 % je ispod 20 %.'), findsOneWidget);

    final fertilization = find.byKey(
      SoilRecommendationKeys.item(SoilRecommendationType.fertilization),
    );
    expect(
      find.descendant(of: fertilization, matching: find.text('Gnojidba')),
      findsOneWidget,
    );
    expect(find.text('pH 5,1 je 5,5 ili niži.'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('navodnjavanje je prikazano prije gnojidbe', (tester) async {
    await pumpSection(tester, record());

    final irrigationTop = tester.getTopLeft(
      find.byKey(SoilRecommendationKeys.item(SoilRecommendationType.irrigation)),
    );
    final fertilizationTop = tester.getTopLeft(
      find.byKey(
        SoilRecommendationKeys.item(SoilRecommendationType.fertilization),
      ),
    );

    expect(irrigationTop.dy, lessThan(fertilizationTop.dy));
  });

  testWidgets('uvijek prikazuje napomenu o orijentacijskim preporukama', (
    tester,
  ) async {
    for (final value in [null, record()]) {
      await pumpSection(tester, value);

      expect(
        find.textContaining('Ne zamjenjuju stručnu analizu tla.'),
        findsOneWidget,
      );
    }
  });
}
