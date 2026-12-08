import 'package:agri_smart_guide/features/recommendations/domain/daily_conditions.dart';
import 'package:agri_smart_guide/features/recommendations/domain/weather_recommendation.dart';
import 'package:agri_smart_guide/features/weather/domain/weather_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DailyConditions.fromDailyWeather', () {
    test('prenosi sve podatke dana iz prognoze', () {
      final day = DailyWeather(
        date: DateTime(2026, 12, 3),
        weatherCode: 61,
        maxTemperature: 9.0,
        minTemperature: -1.5,
        precipitationSum: 8.4,
        precipitationProbability: 90,
        maxWindSpeed: 24.5,
      );

      final conditions = DailyConditions.fromDailyWeather(day);

      expect(conditions.date, DateTime(2026, 12, 3));
      expect(conditions.weatherCode, 61);
      expect(conditions.maxTemperature, 9.0);
      expect(conditions.minTemperature, -1.5);
      expect(conditions.precipitationSum, 8.4);
      expect(conditions.precipitationProbability, 90);
      expect(conditions.maxWindSpeed, 24.5);
    });

    test('nedostajući podaci ostaju null', () {
      final day = DailyWeather(
        date: DateTime(2026, 12, 3),
        weatherCode: 3,
        maxTemperature: 5.0,
        minTemperature: 1.0,
      );

      final conditions = DailyConditions.fromDailyWeather(day);

      expect(conditions.precipitationSum, isNull);
      expect(conditions.precipitationProbability, isNull);
      expect(conditions.maxWindSpeed, isNull);
    });
  });

  group('RecommendationLevel', () {
    test('poredak ide od upozorenja prema povoljnom', () {
      expect(
        RecommendationLevel.avoid.index,
        lessThan(RecommendationLevel.caution.index),
      );
      expect(
        RecommendationLevel.caution.index,
        lessThan(RecommendationLevel.favorable.index),
      );
    });
  });
}
