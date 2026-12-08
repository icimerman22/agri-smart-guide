import 'package:agri_smart_guide/features/recommendations/domain/daily_conditions.dart';
import 'package:agri_smart_guide/features/recommendations/domain/missing_data.dart';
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

    test('odgađa prskanje kad je prehladno, i bez podataka o kiši', () {
      final result = rule.evaluate(
        day(
          minTemperature: -7,
          maxTemperature: -1,
          precipitationSum: null,
          precipitationProbability: null,
          maxWindSpeed: null,
        ),
      )!;
      expect(result.level, RecommendationLevel.avoid);
      expect(
        result.reason,
        'Najviša temperatura -1 °C, prehladno za djelovanje sredstva.',
      );
    });

    test('odgađa prskanje kad je najavljen snijeg uz 0 mm oborina', () {
      final result = rule.evaluate(
        day(weatherCode: 73, maxTemperature: 6, precipitationSum: 0),
      )!;
      expect(result.level, RecommendationLevel.avoid);
      expect(result.reason, 'Najavljen je snijeg.');
    });

    test('odgađa prskanje uz grmljavinu', () {
      final result = rule.evaluate(day(weatherCode: 95))!;
      expect(result.level, RecommendationLevel.avoid);
      expect(result.reason, contains('grmljavinsko'));
    });

    test('na 5 °C prskanje je opet moguće', () {
      final result = rule.evaluate(day(maxTemperature: 5))!;
      expect(result.level, RecommendationLevel.favorable);
    });

    test('oprez s oznakom kad nedostaje dio podataka', () {
      final result = rule.evaluate(day(maxWindSpeed: null))!;
      expect(result.level, RecommendationLevel.caution);
      expect(result.basedOnIncompleteData, isTrue);
      expect(result.reason, 'Nedostaje podatak o vjetru.');
    });

    test('odgađa prskanje zbog kiše i kad nedostaje vjetar', () {
      final result = rule.evaluate(
        day(precipitationSum: 8.4, maxWindSpeed: null),
      )!;
      expect(result.level, RecommendationLevel.avoid);
      expect(result.basedOnIncompleteData, isFalse);
    });

    test('nema preporuke kad nedostaju svi podaci', () {
      expect(
        rule.evaluate(
          day(
            precipitationSum: null,
            precipitationProbability: null,
            maxWindSpeed: null,
          ),
        ),
        isNull,
      );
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

    test('za vrućeg dana bez podatka o kiši savjetuje provjeru tla', () {
      final result = rule.evaluate(
        day(maxTemperature: 31, precipitationSum: null),
      )!;
      expect(result.level, RecommendationLevel.caution);
      expect(result.basedOnIncompleteData, isTrue);
      expect(result.reason, contains('Nedostaje podatak o količini oborina.'));
    });

    test('nema preporuke za umjeren dan bez podatka o kiši', () {
      expect(rule.evaluate(day(precipitationSum: null)), isNull);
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

    test('oprez s oznakom kad nedostaje vjetar', () {
      final result = rule.evaluate(day(maxWindSpeed: null))!;
      expect(result.level, RecommendationLevel.caution);
      expect(result.basedOnIncompleteData, isTrue);
      expect(result.reason, 'Oborine 0.0 mm. Nedostaje podatak o vjetru.');
    });

    test('jak vjetar daje oprez i kad nedostaju oborine', () {
      final result = rule.evaluate(
        day(precipitationSum: null, maxWindSpeed: 45),
      )!;
      expect(result.level, RecommendationLevel.caution);
      expect(result.reason, 'Vjetar do 45 km/h.');
    });

    test('nema preporuke kad nedostaju i oborine i vjetar', () {
      expect(
        rule.evaluate(day(precipitationSum: null, maxWindSpeed: null)),
        isNull,
      );
    });
  });

  group('missingDataReason', () {
    test('jedan podatak u jednini', () {
      expect(missingDataReason(['vjetru']), 'Nedostaje podatak o vjetru.');
    });

    test('više podataka u množini, spojeno s "i"', () {
      expect(
        missingDataReason([
          'količini oborina',
          'vjerojatnosti oborina',
          'vjetru',
        ]),
        'Nedostaju podaci o količini oborina, vjerojatnosti oborina i vjetru.',
      );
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
