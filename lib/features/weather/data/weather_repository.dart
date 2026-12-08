import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../domain/weather_model.dart';

class WeatherException implements Exception {
  final String message;
  const WeatherException(this.message);

  @override
  String toString() => message;
}

class WeatherRepository {
  WeatherRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const String _baseUrl = 'https://api.open-meteo.com/v1/forecast';

  Future<WeatherForecast> getForecast({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
        'current': 'temperature_2m,weather_code,wind_speed_10m',
        'daily': 'weather_code,temperature_2m_max,temperature_2m_min,'
            'precipitation_sum,precipitation_probability_max,'
            'wind_speed_10m_max',
        'timezone': 'auto',
      },
    );

    try {
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        throw const WeatherException(
          'Vremenski servis trenutačno nije dostupan. Pokušajte ponovno kasnije.',
        );
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return WeatherForecast.fromJson(decoded);
    } on SocketException {
      throw const WeatherException(
        'Nema internetske veze. Provjerite mrežu i pokušajte ponovno.',
      );
    } on TimeoutException {
      throw const WeatherException(
        'Zahtjev za vremensku prognozu je istekao. Pokušajte ponovno.',
      );
    } on FormatException {
      throw const WeatherException(
        'Neispravan format odgovora vremenskog servisa.',
      );
    } on WeatherException {
      rethrow;
    } catch (_) {
      throw const WeatherException(
        'Došlo je do pogreške prilikom dohvaćanja vremenske prognoze.',
      );
    }
  }
}