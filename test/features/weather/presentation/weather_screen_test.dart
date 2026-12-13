import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:agri_smart_guide/features/weather/data/open_meteo_weather_repository.dart';
import 'package:agri_smart_guide/features/weather/presentation/weather_screen.dart';

void main() {
  testWidgets('prikazuje trenutačno vrijeme i višednevnu prognozu',
          (tester) async {
        final mockClient = MockClient((request) async {
          final payload = {
            'latitude': 46.384,
            'longitude': 16.438,
            'current': {
              'temperature_2m': 16.0,
              'weather_code': 0,
              'wind_speed_10m': 8.0,
            },
            'daily': {
              'time': ['2026-11-29', '2026-11-30'],
              'weather_code': [3, 61],
              'temperature_2m_max': [17.0, 13.0],
              'temperature_2m_min': [6.0, 5.0],
            },
          };
          return http.Response(jsonEncode(payload), 200);
        });

        await tester.pumpWidget(
          MaterialApp(
            home: WeatherScreen(
              weatherRepository: OpenMeteoWeatherRepository(client: mockClient),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('16.0 °C'), findsOneWidget);
        expect(find.text('Vedro'), findsOneWidget);
        expect(find.text('Oblačno'), findsOneWidget);
        expect(find.text('Višednevna prognoza'), findsOneWidget);
        expect(find.textContaining('17'), findsAtLeastNWidgets(1));
        expect(find.textContaining('6'), findsAtLeastNWidgets(1));
      });

  testWidgets('prikazuje poruku o grešci i gumb za ponovni pokušaj',
          (tester) async {
        final mockClient = MockClient((request) async {
          return http.Response('Service Unavailable', 503);
        });

        await tester.pumpWidget(
          MaterialApp(
            home: WeatherScreen(
              weatherRepository: OpenMeteoWeatherRepository(client: mockClient),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text(
            'Vremenski servis trenutačno nije dostupan. Pokušajte ponovno kasnije.',
          ),
          findsOneWidget,
        );
        expect(find.text('Pokušaj ponovno'), findsOneWidget);
      });
}