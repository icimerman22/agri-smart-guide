class CurrentWeather {
  final double temperature;
  final int weatherCode;
  final double? windSpeed;
  final int? humidity;

  const CurrentWeather({
    required this.temperature,
    required this.weatherCode,
    this.windSpeed,
    this.humidity,
  });

  factory CurrentWeather.fromJson(Map<String, dynamic> json) {
    return CurrentWeather(
      temperature: (json['temperature_2m'] as num).toDouble(),
      weatherCode: (json['weather_code'] as num).toInt(),
      humidity: (json['relative_humidity_2m'] as num?)?.round(),
      windSpeed: json['wind_speed_10m'] != null
          ? (json['wind_speed_10m'] as num).toDouble()
          : null,
    );
  }
}

class DailyWeather {
  final DateTime date;
  final int weatherCode;
  final double maxTemperature;
  final double minTemperature;

  /// Ukupna količina oborina u danu (mm). Null ako servis ne vrati podatak.
  final double? precipitationSum;

  /// Najveća vjerojatnost oborina u danu (%). Null ako podatak nedostaje.
  final int? precipitationProbability;

  /// Najveća brzina vjetra u danu (km/h). Null ako podatak nedostaje.
  final double? maxWindSpeed;

  const DailyWeather({
    required this.date,
    required this.weatherCode,
    required this.maxTemperature,
    required this.minTemperature,
    this.precipitationSum,
    this.precipitationProbability,
    this.maxWindSpeed,
  });
}

/// Vraća vrijednost na indeksu [index] iz neobaveznog niza [values].
/// Open-Meteo može izostaviti cijeli niz ili vratiti null za pojedini dan,
/// pa u oba slučaja vraćamo null umjesto da parsiranje padne.
double? _optionalDouble(List<dynamic>? values, int index) {
  if (values == null || index >= values.length) return null;
  final value = values[index];
  return value is num ? value.toDouble() : null;
}

class WeatherForecast {
  final double latitude;
  final double longitude;
  final CurrentWeather current;
  final List<DailyWeather> daily;

  const WeatherForecast({
    required this.latitude,
    required this.longitude,
    required this.current,
    required this.daily,
  });

  factory WeatherForecast.fromJson(Map<String, dynamic> json) {
    final currentJson = json['current'] as Map<String, dynamic>;
    final dailyJson = json['daily'] as Map<String, dynamic>;

    final times = List<String>.from(dailyJson['time'] as List);
    final codes = List<num>.from(dailyJson['weather_code'] as List);
    final maxTemps = List<num>.from(dailyJson['temperature_2m_max'] as List);
    final minTemps = List<num>.from(dailyJson['temperature_2m_min'] as List);
    final precipitationSums = dailyJson['precipitation_sum'] as List?;
    final precipitationProbabilities =
        dailyJson['precipitation_probability_max'] as List?;
    final maxWindSpeeds = dailyJson['wind_speed_10m_max'] as List?;

    final dailyList = <DailyWeather>[];
    for (var i = 0; i < times.length; i++) {
      dailyList.add(
        DailyWeather(
          date: DateTime.parse(times[i]),
          weatherCode: codes[i].toInt(),
          maxTemperature: maxTemps[i].toDouble(),
          minTemperature: minTemps[i].toDouble(),
          precipitationSum: _optionalDouble(precipitationSums, i),
          precipitationProbability: _optionalDouble(
            precipitationProbabilities,
            i,
          )?.round(),
          maxWindSpeed: _optionalDouble(maxWindSpeeds, i),
        ),
      );
    }

    return WeatherForecast(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      current: CurrentWeather.fromJson(currentJson),
      daily: dailyList,
    );
  }
}
