import 'package:agri_smart_guide/app/theme/app_theme.dart';
import 'package:agri_smart_guide/features/home/presentation/dashboard_cards.dart';
import 'package:agri_smart_guide/features/weather/domain/weather_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
