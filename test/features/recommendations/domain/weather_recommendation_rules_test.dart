import 'package:agri_smart_guide/features/recommendations/domain/daily_conditions.dart';
import 'package:agri_smart_guide/features/recommendations/domain/rules/field_work_rule.dart';
import 'package:agri_smart_guide/features/recommendations/domain/rules/frost_rule.dart';
import 'package:agri_smart_guide/features/recommendations/domain/rules/irrigation_rule.dart';
import 'package:agri_smart_guide/features/recommendations/domain/rules/spraying_rule.dart';
import 'package:agri_smart_guide/features/recommendations/domain/weather_recommendation.dart';
import 'package:agri_smart_guide/features/recommendations/domain/weather_recommendation_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Gradi dan s mirnim, suhim i umjerenim vremenom koji testovi mijenjaju
/// samo u onome što provjeravaju.
DailyConditions day({
  int weatherCode = 1,
  double minTemperature = 8,
  double maxTemperature = 18,
  double? precipitationSum = 0,
  int? precipitationProbability = 10,
  double? maxWindSpeed = 8,
}) {
  return DailyConditions(
    date: DateTime(2026, 12, 3),
    weatherCode: weatherCode,
    minTemperature: minTemperature,
    maxTemperature: maxTemperature,
    precipitationSum: precipitationSum,
    precipitationProbability: precipitationProbability,
    maxWindSpeed: maxWindSpeed,
  );
}

void main() {
  group('SprayingRule', () {
    const rule = SprayingRule();

    test('povoljno kad je suho i mirno', () {
      final result = rule.evaluate(day())!;
      expect(result.activity, RecommendationActivity.spraying);
      expect(result.level, RecommendationLevel.favorable);
    });

    test('odgađa prskanje kad se očekuje kiša', () {
      final result = rule.evaluate(day(precipitationSum: 8.4))!;
      expect(result.level, RecommendationLevel.avoid);
      expect(result.reason, 'Očekuje se 8.4 mm oborina.');
    });

    test('odgađa prskanje uz veliku vjerojatnost oborina', () {
      final result = rule.evaluate(day(precipitationProbability: 70))!;
      expect(result.level, RecommendationLevel.avoid);
      expect(result.reason, contains('70 %'));
    });

    test('odgađa prskanje uz jak vjetar', () {
      final result = rule.evaluate(day(maxWindSpeed: 25))!;
      expect(result.level, RecommendationLevel.avoid);
      expect(result.reason, contains('25 km/h'));
    });

    test('oprez uz umjerenu vjerojatnost oborina ili vjetar', () {
      expect(
        rule.evaluate(day(precipitationProbability: 40))!.level,
        RecommendationLevel.caution,
      );
      expect(
        rule.evaluate(day(maxWindSpeed: 16))!.level,
        RecommendationLevel.caution,
      );
    });

    test('nema preporuke kad nedostaju oborine ili vjetar', () {
      expect(rule.evaluate(day(precipitationSum: null)), isNull);
      expect(rule.evaluate(day(precipitationProbability: null)), isNull);
      expect(rule.evaluate(day(maxWindSpeed: null)), isNull);
    });
  });

  group('IrrigationRule', () {
    const rule = IrrigationRule();

    test('preporučuje navodnjavanje za suhog i vrućeg dana', () {
      final result = rule.evaluate(day(maxTemperature: 31))!;
      expect(result.activity, RecommendationActivity.irrigation);
      expect(result.level, RecommendationLevel.favorable);
      expect(result.reason, contains('31 °C'));
    });

    test('navodnjavanje nije potrebno kad pada dovoljno kiše', () {
      final result = rule.evaluate(day(precipitationSum: 6))!;
      expect(result.level, RecommendationLevel.avoid);
      expect(result.message, 'Navodnjavanje nije potrebno');
    });

    test('ne navodnjava se kad je mraz, i bez podatka o oborinama', () {
      final result = rule.evaluate(
        day(minTemperature: -1, precipitationSum: null),
      )!;
      expect(result.level, RecommendationLevel.avoid);
      expect(result.message, 'Ne navodnjavajte');
    });

    test('nema preporuke za umjeren dan', () {
      expect(rule.evaluate(day()), isNull);
    });

    test('nema preporuke kad nedostaju oborine', () {
      expect(
        rule.evaluate(day(maxTemperature: 31, precipitationSum: null)),
        isNull,
      );
    });
  });

  group('FrostRule', () {
    const rule = FrostRule();

    test('jak mraz na -2 °C i niže', () {
      final result = rule.evaluate(day(minTemperature: -9.6))!;
      expect(result.activity, RecommendationActivity.frostProtection);
      expect(result.level, RecommendationLevel.avoid);
      expect(result.reason, 'Najniža temperatura -10 °C.');
    });

    test('moguć mraz između -2 i 2 °C', () {
      final result = rule.evaluate(day(minTemperature: 1))!;
      expect(result.level, RecommendationLevel.caution);
    });

    test('nema preporuke kad je toplije od 2 °C', () {
      expect(rule.evaluate(day(minTemperature: 3)), isNull);
    });
  });

  group('FieldWorkRule', () {
    const rule = FieldWorkRule();

    test('povoljno kad je suho i mirno', () {
      final result = rule.evaluate(day())!;
      expect(result.activity, RecommendationActivity.fieldWork);
      expect(result.level, RecommendationLevel.favorable);
    });

    test('odgađa radove za grmljavine, i bez ostalih podataka', () {
      final result = rule.evaluate(
        day(weatherCode: 95, precipitationSum: null, maxWindSpeed: null),
      )!;
      expect(result.level, RecommendationLevel.avoid);
      expect(result.reason, contains('grmljavinsko'));
    });

    test('odgađa radove kad pada snijeg', () {
      final result = rule.evaluate(day(weatherCode: 73))!;
      expect(result.level, RecommendationLevel.avoid);
      expect(result.reason, contains('snijeg'));
    });

    test('odgađa radove uz obilne oborine', () {
      final result = rule.evaluate(day(precipitationSum: 12))!;
      expect(result.level, RecommendationLevel.avoid);
    });

    test('oprez uz umjerene oborine ili jak vjetar', () {
      expect(
        rule.evaluate(day(precipitationSum: 3))!.level,
        RecommendationLevel.caution,
      );
      expect(
        rule.evaluate(day(maxWindSpeed: 45))!.level,
        RecommendationLevel.caution,
      );
    });

    test('nema preporuke kad nedostaju oborine ili vjetar', () {
      expect(rule.evaluate(day(precipitationSum: null)), isNull);
      expect(rule.evaluate(day(maxWindSpeed: null)), isNull);
    });
  });

  group('weatherRecommendationRules', () {
    test('registar sadrži po jedno pravilo za svaku aktivnost', () {
      final activities = weatherRecommendationRules
          .map((rule) => rule.activity)
          .toList();
      expect(activities, unorderedEquals(RecommendationActivity.values));
    });
  });
}
