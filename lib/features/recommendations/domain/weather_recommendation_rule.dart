import 'daily_conditions.dart';
import 'weather_recommendation.dart';

/// Zajedničko sučelje svih pravila za preporuke prema vremenu (strategija).
///
/// Svako pravilo je zasebna klasa koja procjenjuje jednu aktivnost.
/// Kod više razine (servis i zaslon) zna samo za ovo sučelje, a konkretna
/// pravila se navode u registru [weatherRecommendationRules].
abstract class WeatherRecommendationRule {
  const WeatherRecommendationRule();

  /// Aktivnost koju ovo pravilo procjenjuje.
  RecommendationActivity get activity;

  /// Vraća preporuku za zadani dan ili null ako pravilo za taj dan nema
  /// što preporučiti.
  WeatherRecommendation? evaluate(DailyConditions day);
}
