import 'dart:convert';

import 'package:agri_smart_guide/features/recommendations/domain/weather_recommendation.dart';
import 'package:agri_smart_guide/features/recommendations/domain/weather_recommendation_service.dart';
import 'package:agri_smart_guide/features/recommendations/presentation/recommendation_keys.dart';
import 'package:agri_smart_guide/features/weather/data/open_meteo_weather_repository.dart';
import 'package:agri_smart_guide/features/weather/presentation/weather_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Odgovor Open-Meteo s tri primjera dana: kišnim, ledenim i vrućim.
Map<String, dynamic> samplePayload() => {
  'latitude': 46.3,
  'longitude': 16.3,
  'current': {
    'temperature_2m': 6.0,
    'weather_code': 63,
    'wind_speed_10m': 18.0,
  },
  'daily': {
    'time': ['2026-12-03', '2026-12-04', '2026-12-05'],
    'weather_code': [63, 0, 0],
    'temperature_2m_max': [9.0, -0.6, 31.0],
    'temperature_2m_min': [4.0, -9.6, 16.0],
    'precipitation_sum': [12.0, 0.0, 0.0],
    'precipitation_probability_max': [95, 0, 5],
    'wind_speed_10m_max': [30.0, 6.0, 8.0],
  },
};

Future<void> pumpWeatherScreen(
  WidgetTester tester,
  MockClient client, {
  WeatherRecommendationService recommendationService =
      const WeatherRecommendationService(),
}) async {
  tester.view.physicalSize = const Size(360 * 3, 800 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: WeatherScreen(
        weatherRepository: OpenMeteoWeatherRepository(client: client),
        recommendationService: recommendationService,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).last,
  );
}

void main() {
  testWidgets('ispod prognoze prikazuje preporuke za primjere dana', (
    tester,
  ) async {
    final client = MockClient(
      (_) async => http.Response(jsonEncode(samplePayload()), 200),
    );

    await pumpWeatherScreen(tester, client);
    await scrollTo(tester, find.byKey(RecommendationKeys.section));

    expect(find.text('Preporuke'), findsOneWidget);

    // Kišni dan: prskanje se odgađa zbog 12 mm kiše.
    await scrollTo(
      tester,
      find.byKey(
        RecommendationKeys.item(
          DateTime(2026, 12, 3),
          RecommendationActivity.spraying,
        ),
      ),
    );
    expect(find.text('Očekuje se 12.0 mm oborina.'), findsWidgets);

    // Ledeni dan: upozorenje na jak mraz.
    await scrollTo(
      tester,
      find.text('Jak mraz: pokrijte osjetljive kulture i ne sadite'),
    );
    expect(find.text('Najniža temperatura -10 °C.'), findsOneWidget);

    // Vrući dan: preporučeno navodnjavanje.
    await scrollTo(tester, find.text('Navodnjavajte rano ujutro ili navečer'));
    expect(find.text('Suho i vruće, do 31 °C.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bez podataka o oborinama i vjetru označava preporuke', (
    tester,
  ) async {
    final payload = samplePayload();
    final daily = payload['daily'] as Map<String, dynamic>;
    daily
      ..remove('precipitation_sum')
      ..remove('precipitation_probability_max')
      ..remove('wind_speed_10m_max');
    final client = MockClient(
      (_) async => http.Response(jsonEncode(payload), 200),
    );

    await pumpWeatherScreen(tester, client);
    await scrollTo(
      tester,
      find.byKey(
        RecommendationKeys.incomplete(
          DateTime(2026, 12, 5),
          RecommendationActivity.irrigation,
        ),
      ),
    );

    expect(
      find.text('Provjerite vlažnost tla prije navodnjavanja'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('pri grešci servisa ne prikazuje preporuke', (tester) async {
    final client = MockClient((_) async => http.Response('Greška', 500));

    await pumpWeatherScreen(tester, client);

    expect(find.text('Pokušaj ponovno'), findsOneWidget);
    expect(find.byKey(RecommendationKeys.section), findsNothing);
  });

  testWidgets('koristi servis predan zaslonu', (tester) async {
    final client = MockClient(
      (_) async => http.Response(jsonEncode(samplePayload()), 200),
    );

    await pumpWeatherScreen(
      tester,
      client,
      recommendationService: const WeatherRecommendationService(rules: []),
    );
    await scrollTo(tester, find.byKey(RecommendationKeys.empty));

    expect(
      find.text('Nema posebnih preporuka za ovo razdoblje.'),
      findsOneWidget,
    );
  });
}
