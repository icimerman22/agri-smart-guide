import 'package:agri_smart_guide/features/recommendations/domain/weather_recommendation.dart';
import 'package:agri_smart_guide/features/recommendations/domain/weather_recommendation_service.dart';
import 'package:agri_smart_guide/features/recommendations/presentation/recommendation_keys.dart';
import 'package:agri_smart_guide/features/recommendations/presentation/recommendations_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final day1 = DateTime(2026, 12, 3);
final day2 = DateTime(2026, 12, 4);

WeatherRecommendation recommendation(
  DateTime date,
  RecommendationActivity activity,
  RecommendationLevel level, {
  String message = 'Uputa',
  String reason = 'Razlog.',
  bool incomplete = false,
}) {
  return WeatherRecommendation(
    date: date,
    activity: activity,
    level: level,
    message: message,
    reason: reason,
    basedOnIncompleteData: incomplete,
  );
}

Future<void> pumpSection(
  WidgetTester tester,
  List<DailyRecommendations> days,
) async {
  // Širina tipičnog mobitela, da se uhvati i prelijevanje teksta.
  tester.view.physicalSize = const Size(360 * 3, 800 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ListView(children: [RecommendationsSection(days: days)]),
      ),
    ),
  );
}

void main() {
  testWidgets('prikazuje naslov, datume i preporuke po danima', (tester) async {
    await pumpSection(tester, [
      DailyRecommendations(
        date: day1,
        recommendations: [
          recommendation(
            day1,
            RecommendationActivity.spraying,
            RecommendationLevel.avoid,
            message: 'Odgodite prskanje',
            reason: 'Očekuje se 8.4 mm oborina.',
          ),
        ],
      ),
      DailyRecommendations(
        date: day2,
        recommendations: [
          recommendation(
            day2,
            RecommendationActivity.frostProtection,
            RecommendationLevel.caution,
            message: 'Moguć mraz: zaštitite osjetljive kulture',
          ),
        ],
      ),
    ]);

    expect(find.text('Preporuke'), findsOneWidget);
    expect(find.byKey(RecommendationKeys.day(day1)), findsOneWidget);
    expect(find.byKey(RecommendationKeys.day(day2)), findsOneWidget);
    expect(find.text('03.12.2026'), findsOneWidget);
    expect(find.text('04.12.2026'), findsOneWidget);
    expect(find.text('Odgodite prskanje'), findsOneWidget);
    expect(find.text('Očekuje se 8.4 mm oborina.'), findsOneWidget);
    expect(find.text('Prskanje'), findsOneWidget);
    expect(find.text('Zaštita od mraza'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('prikazuje oznaku razine u boji', (tester) async {
    await pumpSection(tester, [
      DailyRecommendations(
        date: day1,
        recommendations: [
          recommendation(
            day1,
            RecommendationActivity.spraying,
            RecommendationLevel.avoid,
          ),
          recommendation(
            day1,
            RecommendationActivity.fieldWork,
            RecommendationLevel.favorable,
          ),
        ],
      ),
    ]);

    final context = tester.element(find.byType(RecommendationsSection));
    final avoidLabel = tester.widget<Text>(find.text('Ne preporučuje se'));
    final favorableLabel = tester.widget<Text>(find.text('Povoljno'));

    expect(
      avoidLabel.style!.color,
      levelColor(context, RecommendationLevel.avoid),
    );
    expect(
      favorableLabel.style!.color,
      levelColor(context, RecommendationLevel.favorable),
    );
  });

  testWidgets('označava preporuke s nepotpunim podacima', (tester) async {
    await pumpSection(tester, [
      DailyRecommendations(
        date: day1,
        recommendations: [
          recommendation(
            day1,
            RecommendationActivity.spraying,
            RecommendationLevel.caution,
            reason:
                'Nedostaju podaci o količini oborina, '
                'vjerojatnosti oborina i vjetru.',
            incomplete: true,
          ),
          recommendation(
            day1,
            RecommendationActivity.frostProtection,
            RecommendationLevel.caution,
          ),
        ],
      ),
    ]);

    expect(
      find.byKey(
        RecommendationKeys.incomplete(day1, RecommendationActivity.spraying),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(
        RecommendationKeys.incomplete(
          day1,
          RecommendationActivity.frostProtection,
        ),
      ),
      findsNothing,
    );
    expect(find.text('Nepotpuni podaci'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bez preporuka prikazuje poruku', (tester) async {
    await pumpSection(tester, []);

    expect(find.byKey(RecommendationKeys.empty), findsOneWidget);
    expect(
      find.text('Nema posebnih preporuka za ovo razdoblje.'),
      findsOneWidget,
    );
  });
}
