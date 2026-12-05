import 'package:agri_smart_guide/features/soil/domain/recommendations/rules/soil_fertilization_rule.dart';
import 'package:agri_smart_guide/features/soil/domain/recommendations/rules/soil_irrigation_rule.dart';
import 'package:agri_smart_guide/features/soil/domain/recommendations/soil_recommendation.dart';
import 'package:agri_smart_guide/features/soil/domain/recommendations/soil_recommendation_rules.dart';
import 'package:agri_smart_guide/features/soil/domain/soil_record.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

SoilRecord record({double ph = 6.5, double moisturePercent = 25}) {
  final time = Timestamp.fromDate(DateTime.utc(2026, 12, 5));
  return SoilRecord(
    id: 'record-1',
    ownerId: 'user-1',
    parcelId: 'parcel-1',
    ph: ph,
    moisturePercent: moisturePercent,
    measuredAt: time,
    createdAt: time,
    updatedAt: time,
  );
}

void main() {
  group('SoilIrrigationRule', () {
    const rule = SoilIrrigationRule();

    SoilRecommendationLevel levelFor(double moisture) =>
        rule.evaluate(record(moisturePercent: moisture)).level;

    test('potrebno kad je vlažnost ispod 20 %', () {
      final result = rule.evaluate(record(moisturePercent: 15));

      expect(result.type, SoilRecommendationType.irrigation);
      expect(result.level, SoilRecommendationLevel.required);
      expect(result.message, 'Navodnjavanje je potrebno.');
      expect(result.reason, 'Vlažnost tla 15 % je ispod 20 %.');
    });

    test('pratiti kad je vlažnost između 20 i 30 %', () {
      final result = rule.evaluate(record(moisturePercent: 24.5));

      expect(result.level, SoilRecommendationLevel.monitor);
      expect(
        result.message,
        'Navodnjavanje zasad nije potrebno, pratite vlažnost.',
      );
      expect(result.reason, 'Vlažnost tla 24,5 % je između 20 i 30 %.');
    });

    test('nije potrebno kad je vlažnost iznad 30 %', () {
      final result = rule.evaluate(record(moisturePercent: 35));

      expect(result.level, SoilRecommendationLevel.notRequired);
      expect(result.message, 'Navodnjavanje nije potrebno.');
      expect(result.reason, 'Vlažnost tla 35 % je iznad 30 %.');
    });

    test('granične vrijednosti', () {
      expect(levelFor(19.9), SoilRecommendationLevel.required);
      expect(levelFor(20), SoilRecommendationLevel.monitor);
      expect(levelFor(30), SoilRecommendationLevel.monitor);
      expect(levelFor(30.1), SoilRecommendationLevel.notRequired);
    });

    test('krajnje dopuštene vrijednosti', () {
      expect(levelFor(0), SoilRecommendationLevel.required);
      expect(levelFor(100), SoilRecommendationLevel.notRequired);
    });
  });

  group('SoilFertilizationRule', () {
    const rule = SoilFertilizationRule();

    SoilRecommendationLevel levelFor(double ph) =>
        rule.evaluate(record(ph: ph)).level;

    test('potrebna kalcizacija kod kiselog tla', () {
      final result = rule.evaluate(record(ph: 5.1));

      expect(result.type, SoilRecommendationType.fertilization);
      expect(result.level, SoilRecommendationLevel.required);
      expect(result.message, contains('preporučuje se kalcizacija'));
      expect(result.reason, 'pH 5,1 je 5,5 ili niži.');
    });

    test('pratiti kod umjereno kiselog tla', () {
      final result = rule.evaluate(record(ph: 5.8));

      expect(result.level, SoilRecommendationLevel.monitor);
      expect(result.message, startsWith('Umjereno kiselo tlo.'));
      expect(result.reason, 'pH 5,8 je između 5,5 i 6,0.');
    });

    test('nije potrebno kod optimalnog pH', () {
      final result = rule.evaluate(record(ph: 6.6));

      expect(result.level, SoilRecommendationLevel.notRequired);
      expect(result.message, startsWith('pH je optimalan'));
      expect(result.reason, 'pH 6,6 je u optimalnom rasponu 6,0 – 7,5.');
    });

    test('pratiti kod alkalnog tla', () {
      final result = rule.evaluate(record(ph: 8));

      expect(result.level, SoilRecommendationLevel.monitor);
      expect(result.message, startsWith('Alkalno tlo'));
      expect(result.message, contains('Fe, Zn, Mn, B'));
      expect(result.reason, 'pH 8,0 je iznad 7,5.');
    });

    test('granične vrijednosti', () {
      expect(levelFor(5.4), SoilRecommendationLevel.required);
      expect(levelFor(5.5), SoilRecommendationLevel.required);
      expect(levelFor(5.51), SoilRecommendationLevel.monitor);
      expect(levelFor(5.9), SoilRecommendationLevel.monitor);
      expect(levelFor(6.0), SoilRecommendationLevel.notRequired);
      expect(levelFor(7.5), SoilRecommendationLevel.notRequired);
      expect(levelFor(7.6), SoilRecommendationLevel.monitor);
    });

    test('krajnje dopuštene vrijednosti', () {
      expect(levelFor(0), SoilRecommendationLevel.required);
      expect(levelFor(14), SoilRecommendationLevel.monitor);
    });
  });

  test('registar daje navodnjavanje pa gnojidbu', () {
    expect(soilRecommendationRules.map((rule) => rule.type), [
      SoilRecommendationType.irrigation,
      SoilRecommendationType.fertilization,
    ]);
  });
}
