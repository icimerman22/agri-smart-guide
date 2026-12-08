import '../daily_conditions.dart';
import '../missing_data.dart';
import '../weather_codes.dart';
import '../weather_recommendation.dart';
import '../weather_recommendation_rule.dart';

/// Prskanje zaštitnim sredstvima: kiša ispire sredstvo, a vjetar ga nosi
/// izvan parcele.
class SprayingRule extends WeatherRecommendationRule {
  const SprayingRule();

  /// Količina oborina (mm) od koje se prskanje odgađa.
  static const double rainAvoidMm = 1.0;

  /// Vjerojatnost oborina (%) od koje se prskanje odgađa.
  static const int rainAvoidProbability = 60;

  /// Vjerojatnost oborina (%) od koje se savjetuje oprez.
  static const int rainCautionProbability = 30;

  /// Brzina vjetra (km/h) od koje se prskanje odgađa.
  static const double windAvoidKmh = 20.0;

  /// Brzina vjetra (km/h) od koje se savjetuje oprez.
  static const double windCautionKmh = 15.0;

  /// Najviša dnevna temperatura (°C) ispod koje sredstvo ne djeluje dobro.
  static const double minEffectiveTemperature = 5.0;

  @override
  RecommendationActivity get activity => RecommendationActivity.spraying;

  @override
  WeatherRecommendation? evaluate(DailyConditions day) {
    final rain = day.precipitationSum;
    final probability = day.precipitationProbability;
    final wind = day.maxWindSpeed;

    // Snijeg, nevrijeme i hladnoća ovise samo o kodu i temperaturi, pa
    // vrijede i kad podaci o oborinama i vjetru nedostaju.
    if (WeatherCodes.snow.contains(day.weatherCode)) {
      return _recommend(
        day,
        RecommendationLevel.avoid,
        'Odgodite prskanje',
        'Najavljen je snijeg.',
      );
    }
    if (WeatherCodes.thunderstorm.contains(day.weatherCode)) {
      return _recommend(
        day,
        RecommendationLevel.avoid,
        'Odgodite prskanje',
        'Najavljeno je grmljavinsko nevrijeme.',
      );
    }
    if (day.maxTemperature < minEffectiveTemperature) {
      return _recommend(
        day,
        RecommendationLevel.avoid,
        'Odgodite prskanje',
        'Najviša temperatura ${day.maxTemperature.toStringAsFixed(0)} °C, '
            'prehladno za djelovanje sredstva.',
      );
    }

    if (rain == null && probability == null && wind == null) return null;

    // Razlog za odgodu vrijedi i kad ostali podaci nedostaju.
    if (rain != null && rain >= rainAvoidMm) {
      return _recommend(
        day,
        RecommendationLevel.avoid,
        'Odgodite prskanje',
        'Očekuje se ${rain.toStringAsFixed(1)} mm oborina.',
      );
    }
    if (probability != null && probability >= rainAvoidProbability) {
      return _recommend(
        day,
        RecommendationLevel.avoid,
        'Odgodite prskanje',
        'Vjerojatnost oborina je $probability %.',
      );
    }
    if (wind != null && wind >= windAvoidKmh) {
      return _recommend(
        day,
        RecommendationLevel.avoid,
        'Odgodite prskanje',
        'Vjetar do ${wind.toStringAsFixed(0)} km/h raznosi sredstvo.',
      );
    }

    // Bez svih podataka ne možemo tvrditi da su uvjeti povoljni.
    if (rain == null || probability == null || wind == null) {
      return _recommend(
        day,
        RecommendationLevel.caution,
        'Provjerite uvjete prije prskanja',
        missingDataReason([
          if (rain == null) 'količini oborina',
          if (probability == null) 'vjerojatnosti oborina',
          if (wind == null) 'vjetru',
        ]),
        incomplete: true,
      );
    }

    if (probability >= rainCautionProbability || wind >= windCautionKmh) {
      return _recommend(
        day,
        RecommendationLevel.caution,
        'Prskajte uz oprez',
        'Vjerojatnost oborina $probability %, '
            'vjetar do ${wind.toStringAsFixed(0)} km/h.',
      );
    }
    return _recommend(
      day,
      RecommendationLevel.favorable,
      'Povoljni uvjeti za prskanje',
      'Bez oborina, vjetar do ${wind.toStringAsFixed(0)} km/h.',
    );
  }

  WeatherRecommendation _recommend(
    DailyConditions day,
    RecommendationLevel level,
    String message,
    String reason, {
    bool incomplete = false,
  }) {
    return WeatherRecommendation(
      date: day.date,
      activity: activity,
      level: level,
      message: message,
      reason: reason,
      basedOnIncompleteData: incomplete,
    );
  }
}
