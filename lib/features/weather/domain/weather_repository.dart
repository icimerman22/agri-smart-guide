import 'weather_model.dart';

abstract interface class WeatherRepository {
  Future<WeatherForecast> getForecast({
    required double latitude,
    required double longitude,
  });
}

class WeatherException implements Exception {
  final String message;
  const WeatherException(this.message);

  @override
  String toString() => message;
}
