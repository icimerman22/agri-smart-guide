class CurrentWeather {
  final double temperature;
  final int weatherCode;
  final double? windSpeed;

  const CurrentWeather({
    required this.temperature,
    required this.weatherCode,
    this.windSpeed,
  });

  factory CurrentWeather.fromJson(Map<String, dynamic> json) {
    return CurrentWeather(
      temperature: (json['temperature_2m'] as num).toDouble(),
      weatherCode: (json['weather_code'] as num).toInt(),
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

  const DailyWeather({
    required this.date,
    required this.weatherCode,
    required this.maxTemperature,
    required this.minTemperature,
  });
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

    final dailyList = <DailyWeather>[];
    for (var i = 0; i < times.length; i++) {
      dailyList.add(
        DailyWeather(
          date: DateTime.parse(times[i]),
          weatherCode: codes[i].toInt(),
          maxTemperature: maxTemps[i].toDouble(),
          minTemperature: minTemps[i].toDouble(),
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