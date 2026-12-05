import '../../weather/domain/weather_model.dart';
import 'daily_conditions.dart';
import 'weather_recommendation.dart';
import 'weather_recommendation_rule.dart';
import 'weather_recommendation_rules.dart';

/// Preporuke za jedan dan prognoze.
class DailyRecommendations {
  const DailyRecommendations({
    required this.date,
    required this.recommendations,
  });

  final DateTime date;

  /// Preporuke tog dana, sortirane od upozorenja prema povoljnima.
  final List<WeatherRecommendation> recommendations;
}

/// Primjenjuje pravila iz registra na svaki dan prognoze.
///
/// Servis zna samo za sučelje [WeatherRecommendationRule]. Pravila se
/// predaju kroz konstruktor (zadano je [weatherRecommendationRules]), pa se
/// u testovima mogu podmetnuti lažna pravila.
class WeatherRecommendationService {
  const WeatherRecommendationService({this.rules = weatherRecommendationRules});

  final List<WeatherRecommendationRule> rules;

  /// Vraća preporuke po danima, redom po datumu. Dani za koje nijedno
  /// pravilo nema preporuku izostavljaju se.
  List<DailyRecommendations> recommend(WeatherForecast forecast) {
    final days = [...forecast.daily]..sort((a, b) => a.date.compareTo(b.date));

    final result = <DailyRecommendations>[];
    for (final day in days) {
      final conditions = DailyConditions.fromDailyWeather(day);
      final recommendations =
          rules
              .map((rule) => rule.evaluate(conditions))
              .whereType<WeatherRecommendation>()
              .toList()
            ..sort(_byImportance);

      if (recommendations.isNotEmpty) {
        result.add(
          DailyRecommendations(
            date: day.date,
            recommendations: recommendations,
          ),
        );
      }
    }
    return result;
  }

  /// Prvo razina (upozorenja na vrh), zatim redoslijed aktivnosti.
  static int _byImportance(WeatherRecommendation a, WeatherRecommendation b) {
    final byLevel = a.level.index.compareTo(b.level.index);
    if (byLevel != 0) return byLevel;
    return a.activity.index.compareTo(b.activity.index);
  }
}
