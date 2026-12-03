import '../daily_conditions.dart';
import '../missing_data.dart';
import '../weather_recommendation.dart';
import '../weather_recommendation_rule.dart';

/// Radovi na otvorenom (obrada tla, sadnja, berba) prema nevremenu,
/// snijegu, oborinama i vjetru.
class FieldWorkRule extends WeatherRecommendationRule {
  const FieldWorkRule();

  /// WMO kodovi grmljavinskog nevremena.
  static const Set<int> thunderstormCodes = {95, 96, 99};

  /// WMO kodovi snijega i snježnih pljuskova.
  static const Set<int> snowCodes = {71, 73, 75, 77, 85, 86};

  /// Količina oborina (mm) od koje je tlo preraskvašeno za radove.
  static const double heavyRainMm = 10.0;

  /// Količina oborina (mm) od koje se savjetuje oprez.
  static const double moderateRainMm = 2.0;

  /// Brzina vjetra (km/h) od koje se savjetuje oprez.
  static const double strongWindKmh = 40.0;

  @override
  RecommendationActivity get activity => RecommendationActivity.fieldWork;

  @override
  WeatherRecommendation? evaluate(DailyConditions day) {
    if (thunderstormCodes.contains(day.weatherCode)) {
      return _recommend(
        day,
        RecommendationLevel.avoid,
        'Odgodite radove na otvorenom',
        'Najavljeno je grmljavinsko nevrijeme.',
      );
    }
    if (snowCodes.contains(day.weatherCode)) {
      return _recommend(
        day,
        RecommendationLevel.avoid,
        'Odgodite radove na otvorenom',
        'Najavljen je snijeg.',
      );
    }

    final rain = day.precipitationSum;
    final wind = day.maxWindSpeed;
    if (rain == null && wind == null) return null;

    if (rain != null && rain >= heavyRainMm) {
      return _recommend(
        day,
        RecommendationLevel.avoid,
        'Odgodite radove na otvorenom',
        'Očekuje se ${rain.toStringAsFixed(1)} mm oborina, tlo će biti '
            'preraskvašeno.',
      );
    }

    final known = _knownValues(rain, wind);
    if ((rain != null && rain >= moderateRainMm) ||
        (wind != null && wind >= strongWindKmh)) {
      return _recommend(
        day,
        RecommendationLevel.caution,
        'Radove planirajte uz oprez',
        known,
      );
    }

    // Bez svih podataka ne možemo tvrditi da su uvjeti povoljni.
    final missing = [
      if (rain == null) 'količini oborina',
      if (wind == null) 'vjetru',
    ];
    if (missing.isNotEmpty) {
      return _recommend(
        day,
        RecommendationLevel.caution,
        'Provjerite uvjete prije radova',
        '$known ${missingDataReason(missing)}',
        incomplete: true,
      );
    }

    return _recommend(
      day,
      RecommendationLevel.favorable,
      'Povoljni uvjeti za radove na otvorenom',
      known,
    );
  }

  /// Opis poznatih vrijednosti, npr. "Oborine 3.0 mm, vjetar do 8 km/h."
  String _knownValues(double? rain, double? wind) {
    final parts = [
      if (rain != null) 'Oborine ${rain.toStringAsFixed(1)} mm',
      if (wind != null)
        '${rain != null ? 'vjetar' : 'Vjetar'} do '
            '${wind.toStringAsFixed(0)} km/h',
    ];
    return '${parts.join(', ')}.';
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
