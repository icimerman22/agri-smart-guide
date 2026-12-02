import '../../weather/domain/weather_model.dart';

/// Vremenski uvjeti jednog dana nad kojima se primjenjuju pravila preporuka.
///
/// Pravila ne čitaju model prognoze izravno, nego ovaj mali model. Kada se
/// izvor prognoze promijeni (npr. zajednički `WeatherModel` iz `core`
/// modula), mijenja se samo tvornica [DailyConditions.fromDailyWeather],
/// a pravila ostaju ista.
class DailyConditions {
  const DailyConditions({
    required this.date,
    required this.weatherCode,
    required this.minTemperature,
    required this.maxTemperature,
    this.precipitationSum,
    this.precipitationProbability,
    this.maxWindSpeed,
  });

  /// Pretvara dan iz Open-Meteo prognoze u uvjete za pravila.
  factory DailyConditions.fromDailyWeather(DailyWeather day) {
    return DailyConditions(
      date: day.date,
      weatherCode: day.weatherCode,
      minTemperature: day.minTemperature,
      maxTemperature: day.maxTemperature,
      precipitationSum: day.precipitationSum,
      precipitationProbability: day.precipitationProbability,
      maxWindSpeed: day.maxWindSpeed,
    );
  }

  final DateTime date;

  /// WMO kod vremena (npr. 61 = kiša, 95 = grmljavina).
  final int weatherCode;

  /// Najniža dnevna temperatura (°C).
  final double minTemperature;

  /// Najviša dnevna temperatura (°C).
  final double maxTemperature;

  /// Ukupne oborine u danu (mm), null ako podatak nedostaje.
  final double? precipitationSum;

  /// Najveća vjerojatnost oborina u danu (%), null ako podatak nedostaje.
  final int? precipitationProbability;

  /// Najveća brzina vjetra u danu (km/h), null ako podatak nedostaje.
  final double? maxWindSpeed;
}
