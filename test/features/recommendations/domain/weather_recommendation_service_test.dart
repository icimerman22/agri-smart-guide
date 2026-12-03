import 'package:agri_smart_guide/features/recommendations/domain/daily_conditions.dart';
import 'package:agri_smart_guide/features/recommendations/domain/weather_recommendation.dart';
import 'package:agri_smart_guide/features/recommendations/domain/weather_recommendation_rule.dart';
import 'package:agri_smart_guide/features/recommendations/domain/weather_recommendation_rules.dart';
import 'package:agri_smart_guide/features/recommendations/domain/weather_recommendation_service.dart';
import 'package:agri_smart_guide/features/weather/domain/weather_model.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lažno pravilo za testove: razinu preporuke određuje predana funkcija,
/// a null znači da pravilo za taj dan nema preporuku.
class FakeRule extends WeatherRecommendationRule {
  FakeRule(this.activity, this.decide);

  @override
  final RecommendationActivity activity;

  final RecommendationLevel? Function(DailyConditions day) decide;

  /// Dani za koje je servis pozvao ovo pravilo.
  final List<DateTime> evaluatedDays = [];

  @override
  WeatherRecommendation? evaluate(DailyConditions day) {
    evaluatedDays.add(day.date);
    final level = decide(day);
    if (level == null) return null;
    return WeatherRecommendation(
      date: day.date,
      activity: activity,
      level: level,
      message: '${activity.name} ${level.name}',
      reason: 'Lažno pravilo.',
    );
  }
}

DailyWeather dailyWeather(
  DateTime date, {
  int weatherCode = 1,
  double minTemperature = 8,
  double maxTemperature = 18,
  double? precipitationSum = 0,
  int? precipitationProbability = 10,
  double? maxWindSpeed = 8,
}) {
  return DailyWeather(
    date: date,
    weatherCode: weatherCode,
    minTemperature: minTemperature,
    maxTemperature: maxTemperature,
    precipitationSum: precipitationSum,
    precipitationProbability: precipitationProbability,
    maxWindSpeed: maxWindSpeed,
  );
}

WeatherForecast forecastOf(List<DailyWeather> daily) {
  return WeatherForecast(
    latitude: 46.3,
    longitude: 16.3,
    current: const CurrentWeather(temperature: 10, weatherCode: 1),
    daily: daily,
  );
}

void main() {
  final day1 = DateTime(2026, 12, 3);
  final day2 = DateTime(2026, 12, 4);
  final day3 = DateTime(2026, 12, 5);

  group('WeatherRecommendationService s lažnim pravilima', () {
    test('prazna prognoza daje prazan popis', () {
      final service = WeatherRecommendationService(
        rules: [
          FakeRule(
            RecommendationActivity.spraying,
            (_) => RecommendationLevel.favorable,
          ),
        ],
      );

      expect(service.recommend(forecastOf([])), isEmpty);
    });

    test('primjenjuje svako pravilo na svaki dan', () {
      final spraying = FakeRule(
        RecommendationActivity.spraying,
        (_) => RecommendationLevel.favorable,
      );
      final frost = FakeRule(
        RecommendationActivity.frostProtection,
        (_) => null,
      );
      final service = WeatherRecommendationService(rules: [spraying, frost]);

      service.recommend(forecastOf([dailyWeather(day1), dailyWeather(day2)]));

      expect(spraying.evaluatedDays, [day1, day2]);
      expect(frost.evaluatedDays, [day1, day2]);
    });

    test('dani su poredani po datumu i kad prognoza nije', () {
      final service = WeatherRecommendationService(
        rules: [
          FakeRule(
            RecommendationActivity.spraying,
            (_) => RecommendationLevel.favorable,
          ),
        ],
      );

      final result = service.recommend(
        forecastOf([
          dailyWeather(day3),
          dailyWeather(day1),
          dailyWeather(day2),
        ]),
      );

      expect(result.map((d) => d.date), [day1, day2, day3]);
    });

    test('unutar dana upozorenja su prva, zatim redom aktivnosti', () {
      final service = WeatherRecommendationService(
        rules: [
          FakeRule(
            RecommendationActivity.fieldWork,
            (_) => RecommendationLevel.favorable,
          ),
          FakeRule(
            RecommendationActivity.irrigation,
            (_) => RecommendationLevel.caution,
          ),
          FakeRule(
            RecommendationActivity.spraying,
            (_) => RecommendationLevel.favorable,
          ),
          FakeRule(
            RecommendationActivity.frostProtection,
            (_) => RecommendationLevel.avoid,
          ),
        ],
      );

      final recommendations = service
          .recommend(forecastOf([dailyWeather(day1)]))
          .single
          .recommendations;

      expect(recommendations.map((r) => r.activity), [
        RecommendationActivity.frostProtection,
        RecommendationActivity.irrigation,
        RecommendationActivity.spraying,
        RecommendationActivity.fieldWork,
      ]);
    });

    test('dan bez ijedne preporuke se izostavlja', () {
      final service = WeatherRecommendationService(
        rules: [
          FakeRule(
            RecommendationActivity.frostProtection,
            (day) =>
                day.minTemperature <= 2 ? RecommendationLevel.caution : null,
          ),
        ],
      );

      final result = service.recommend(
        forecastOf([
          dailyWeather(day1, minTemperature: 5),
          dailyWeather(day2, minTemperature: -1),
        ]),
      );

      expect(result.single.date, day2);
    });

    test('bez pravila nema preporuka', () {
      const service = WeatherRecommendationService(rules: []);

      expect(service.recommend(forecastOf([dailyWeather(day1)])), isEmpty);
    });
  });

  group('WeatherRecommendationService sa stvarnim pravilima', () {
    test('zadano koristi registar pravila', () {
      expect(
        const WeatherRecommendationService().rules,
        same(weatherRecommendationRules),
      );
    });

    test('kišni, ledeni i vrući dan daju očekivane preporuke', () {
      const service = WeatherRecommendationService();

      final result = service.recommend(
        forecastOf([
          // Kišno i vjetrovito.
          dailyWeather(
            day1,
            weatherCode: 63,
            precipitationSum: 12,
            precipitationProbability: 95,
            maxWindSpeed: 30,
          ),
          // Vedro, ali jak mraz.
          dailyWeather(
            day2,
            weatherCode: 0,
            minTemperature: -9.6,
            maxTemperature: -0.6,
          ),
          // Suho i vruće.
          dailyWeather(
            day3,
            weatherCode: 0,
            minTemperature: 16,
            maxTemperature: 31,
          ),
        ]),
      );

      expect(result.map((d) => d.date), [day1, day2, day3]);

      final rainy = {
        for (final r in result[0].recommendations) r.activity: r.level,
      };
      expect(rainy[RecommendationActivity.spraying], RecommendationLevel.avoid);
      expect(
        rainy[RecommendationActivity.irrigation],
        RecommendationLevel.avoid,
      );
      expect(
        rainy[RecommendationActivity.fieldWork],
        RecommendationLevel.avoid,
      );
      expect(
        rainy.containsKey(RecommendationActivity.frostProtection),
        isFalse,
      );

      // Na ledeni dan mraz i navodnjavanje su upozorenja i idu na vrh.
      final frosty = {
        for (final r in result[1].recommendations) r.activity: r.level,
      };
      expect(
        frosty[RecommendationActivity.frostProtection],
        RecommendationLevel.avoid,
      );
      expect(
        frosty[RecommendationActivity.irrigation],
        RecommendationLevel.avoid,
      );
      expect(result[1].recommendations.first.level, RecommendationLevel.avoid);

      final hot = {
        for (final r in result[2].recommendations) r.activity: r.level,
      };
      expect(
        hot[RecommendationActivity.irrigation],
        RecommendationLevel.favorable,
      );
      expect(
        hot[RecommendationActivity.spraying],
        RecommendationLevel.favorable,
      );
    });

    test(
      'prognoza bez oborina i vjetra ne ruši servis i označava preporuke',
      () {
        const service = WeatherRecommendationService();

        final result = service.recommend(
          forecastOf([
            dailyWeather(
              day1,
              maxTemperature: 28,
              precipitationSum: null,
              precipitationProbability: null,
              maxWindSpeed: null,
            ),
          ]),
        );

        final recommendations = result.single.recommendations;
        expect(recommendations, isNotEmpty);
        expect(recommendations.every((r) => r.basedOnIncompleteData), isTrue);
        expect(
          recommendations.single.activity,
          RecommendationActivity.irrigation,
        );
      },
    );
  });
}
