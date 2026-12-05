import '../daily_conditions.dart';
import '../weather_recommendation.dart';
import '../weather_recommendation_rule.dart';

/// Zaštita od mraza prema najnižoj dnevnoj temperaturi.
class FrostRule extends WeatherRecommendationRule {
  const FrostRule();

  /// Najniža temperatura (°C) do koje je mraz moguć.
  static const double frostPossibleTemperature = 2.0;

  /// Najniža temperatura (°C) do koje se očekuje jak mraz.
  static const double hardFrostTemperature = -2.0;

  @override
  RecommendationActivity get activity => RecommendationActivity.frostProtection;

  @override
  WeatherRecommendation? evaluate(DailyConditions day) {
    final minTemperature = day.minTemperature;
    final reason =
        'Najniža temperatura ${minTemperature.toStringAsFixed(0)} °C.';

    if (minTemperature <= hardFrostTemperature) {
      return WeatherRecommendation(
        date: day.date,
        activity: activity,
        level: RecommendationLevel.avoid,
        message: 'Jak mraz: pokrijte osjetljive kulture i ne sadite',
        reason: reason,
      );
    }
    if (minTemperature <= frostPossibleTemperature) {
      return WeatherRecommendation(
        date: day.date,
        activity: activity,
        level: RecommendationLevel.caution,
        message: 'Moguć mraz: zaštitite osjetljive kulture',
        reason: reason,
      );
    }
    return null;
  }
}
