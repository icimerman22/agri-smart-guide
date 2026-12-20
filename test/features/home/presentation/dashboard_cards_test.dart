import 'package:agri_smart_guide/app/theme/app_theme.dart';
import 'package:agri_smart_guide/features/home/presentation/dashboard_cards.dart';
import 'package:agri_smart_guide/features/weather/domain/weather_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_crop_catalog_data_source.dart';
import '../dashboard_test_helpers.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: ListView(children: [child])),
);

WeatherForecast _forecast(DateTime today, int days) => WeatherForecast(
  latitude: 46.3,
  longitude: 16.3,
  current: const CurrentWeather(temperature: 4, weatherCode: 0),
  daily: [
    for (var i = 0; i < days; i++)
      DailyWeather(
        date: DateTime(today.year, today.month, today.day + i),
        weatherCode: 0,
        maxTemperature: 6.0 + i,
        minTemperature: -2.0 + i,
      ),
  ],
);

void main() {
  group('ActiveCropsCard', () {
    testWidgets('lists active crops and opens "Moje sadnje" on tap', (
      tester,
    ) async {
      var opened = 0;
      await tester.pumpWidget(
        _app(
          ActiveCropsCard(
            ownerId: 'alice',
            plantingRepository: FakePlantings([
              planting('a', stage: 'flowering'),
              planting('b', cropId: 'x', status: 'completed'),
            ]),
            cropDataSource: FakeCropCatalogDataSource(),
            onOpen: () => opened++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rajčica'), findsOneWidget);
      expect(find.text('Cvatnja'), findsOneWidget);
      await tester.tap(find.text('Rajčica'));
      await tester.tap(find.text('Moje sadnje'));
      expect(opened, 2);
    });

    testWidgets('shows a message when nothing is growing', (tester) async {
      await tester.pumpWidget(
        _app(
          ActiveCropsCard(
            ownerId: 'alice',
            plantingRepository: FakePlantings(),
            cropDataSource: FakeCropCatalogDataSource(),
            onOpen: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Trenutačno nema kultura u uzgoju.'), findsOneWidget);
    });

    testWidgets('shows an error with retry that reloads the data', (
      tester,
    ) async {
      final repo = FakePlantings([planting('a')], true);
      await tester.pumpWidget(
        _app(
          ActiveCropsCard(
            ownerId: 'alice',
            plantingRepository: repo,
            cropDataSource: FakeCropCatalogDataSource(),
            onOpen: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kulture nisu dostupne.'), findsOneWidget);
      repo.fail = false;
      await tester.tap(find.text('Pokušaj ponovno'));
      await tester.pumpAndSettle();
      expect(find.text('Rajčica'), findsOneWidget);
    });
  });

  group('ForecastDaysRow', () {
    testWidgets('shows three days after today', (tester) async {
      final now = DateTime(2026, 12, 20);
      await tester.pumpWidget(
        _app(ForecastDaysRow(forecast: _forecast(now, 7), now: now)),
      );
      expect(find.text('Pon'), findsOneWidget);
      expect(find.text('Uto'), findsOneWidget);
      expect(find.text('Sri'), findsOneWidget);
      expect(find.text('Ned'), findsNothing);
      expect(find.text('7° / -1°'), findsOneWidget);
    });

    testWidgets('shows a message without future days', (tester) async {
      final now = DateTime(2026, 12, 20);
      await tester.pumpWidget(
        _app(ForecastDaysRow(forecast: _forecast(now, 1), now: now)),
      );
      expect(
        find.text('Prognoza za sljedeće dane nije dostupna.'),
        findsOneWidget,
      );
    });
  });
}
