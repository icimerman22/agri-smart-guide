import '../daily_conditions.dart';
import '../missing_data.dart';
import '../weather_recommendation.dart';
import '../weather_recommendation_rule.dart';

/// Navodnjavanje: potrebno za vrućih i suhih dana, nepotrebno kad pada
/// kiša, a štetno kad je mraz.
class IrrigationRule extends WeatherRecommendationRule {
  const IrrigationRule();

  /// Količina oborina (mm) uz koju navodnjavanje nije potrebno.
  static const double rainSufficientMm = 5.0;

  /// Količina oborina (mm) ispod koje se dan smatra suhim.
  static const double dryDayMaxMm = 1.0;

  /// Najviša temperatura (°C) od koje se suhi dan smatra vrućim.
  static const double hotDayTemperature = 25.0;

  /// Najniža temperatura (°C) do koje se ne navodnjava zbog smrzavanja.
  static const double freezingTemperature = 0.0;

  @override
  RecommendationActivity get activity => RecommendationActivity.irrigation;

  @override
  WeatherRecommendation? evaluate(DailyConditions day) {
    if (day.minTemperature <= freezingTemperature) {
      return _recommend(
        day,
        RecommendationLevel.avoid,
        'Ne navodnjavajte',
        'Najniža temperatura ${day.minTemperature.toStringAsFixed(0)} °C, '
            'voda se može smrznuti.',
      );
    }

    final isHot = day.maxTemperature >= hotDayTemperature;
    final rain = day.precipitationSum;

    // Za vrućeg dana bez podatka o kiši ipak upozoravamo, uz oznaku.
    if (rain == null) {
      if (!isHot) return null;
      return _recommend(
        day,
        RecommendationLevel.caution,
        'Provjerite vlažnost tla prije navodnjavanja',
        'Vruće, do ${day.maxTemperature.toStringAsFixed(0)} °C. '
            '${missingDataReason(['količini oborina'])}',
        incomplete: true,
      );
    }

    if (rain >= rainSufficientMm) {
      return _recommend(
        day,
        RecommendationLevel.avoid,
        'Navodnjavanje nije potrebno',
        'Očekuje se ${rain.toStringAsFixed(1)} mm oborina.',
      );
    }
    if (rain < dryDayMaxMm && isHot) {
      return _recommend(
        day,
        RecommendationLevel.favorable,
        'Navodnjavajte rano ujutro ili navečer',
        'Suho i vruće, do ${day.maxTemperature.toStringAsFixed(0)} °C.',
      );
    }
    return null;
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
