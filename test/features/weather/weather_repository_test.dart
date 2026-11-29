import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:agri_smart_guide/features/weather/data/weather_repository.dart';
import 'package:agri_smart_guide/features/weather/domain/weather_code_mapper.dart';

void main() {
  group('WeatherCodeMapper', () {
    test('vraća odgovarajući opis na hrvatskom za poznate WMO kodove', () {
      expect(WeatherCodeMapper.describe(0), 'Vedro');
      expect(WeatherCodeMapper.describe(3), 'Oblačno');
      expect(WeatherCodeMapper.describe(61), 'Kiša');
      expect(WeatherCodeMapper.describe(95), 'Grmljavinsko nevrijeme');
    });

    test('vraća zadani opis za nepoznati kod', () {
      expect(WeatherCodeMapper.describe(999), 'Promjenjivo vrijeme');
    });
  });

  group('WeatherRepository', () {
    test('uspješno parsira trenutačne uvjete i višednevnu prognozu', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.host, 'api.open-meteo.com');
        expect(request.url.queryParameters['latitude'], '46.384');
        expect(request.url.queryParameters['longitude'], '16.438');

        final payload = {
          'latitude': 46.384,
          'longitude': 16.438,
          'current': {
            'temperature_2m': 14.5,
            'weather_code': 2,
            'wind_speed_10m': 11.2,
          },
          'daily': {
            'time': ['2026-11-29', '2026-11-30'],
            'weather_code': [3, 61],
            'temperature_2m_max': [12.0, 9.5],
            'temperature_2m_min': [4.0, 3.0],
          },
        };
        return http.Response(jsonEncode(payload), 200);
      });

      final repo = WeatherRepository(client: mockClient);
      final forecast = await repo.getForecast(
        latitude: 46.384,
        longitude: 16.438,
      );

      expect(forecast.current.temperature, 14.5);
      expect(forecast.current.weatherCode, 2);
      expect(forecast.current.windSpeed, 11.2);
      expect(forecast.daily.length, 2);
      expect(forecast.daily.first.maxTemperature, 12.0);
      expect(forecast.daily.first.minTemperature, 4.0);
    });

    test('baca WeatherException kada API vrati grešku (npr. 500)', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Internal Server Error', 500);
      });

      final repo = WeatherRepository(client: mockClient);

      expect(
            () => repo.getForecast(latitude: 46.384, longitude: 16.438),
        throwsA(isA<WeatherException>()),
      );
    });
  });
}