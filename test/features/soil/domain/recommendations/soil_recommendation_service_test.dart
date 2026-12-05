import 'package:agri_smart_guide/features/soil/domain/recommendations/soil_recommendation.dart';
import 'package:agri_smart_guide/features/soil/domain/recommendations/soil_recommendation_rule.dart';
import 'package:agri_smart_guide/features/soil/domain/recommendations/soil_recommendation_service.dart';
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

class _FakeRule extends SoilRecommendationRule {
  const _FakeRule(this.type);

  @override
  final SoilRecommendationType type;

  @override
  SoilRecommendation evaluate(SoilRecord record) => SoilRecommendation(
    type: type,
    level: SoilRecommendationLevel.monitor,
    message: 'Lažna preporuka',
    reason: 'pH ${record.ph}',
  );
}

void main() {
  test('vraća prazan popis kad parcela nema zapis o tlu', () {
    expect(const SoilRecommendationService().recommend(null), isEmpty);
  });

  test('potpun zapis daje preporuku za navodnjavanje i gnojidbu', () {
    final result = const SoilRecommendationService().recommend(
      record(ph: 5.1, moisturePercent: 15),
    );

    expect(result.map((r) => r.type), [
      SoilRecommendationType.irrigation,
      SoilRecommendationType.fertilization,
    ]);
    expect(result.map((r) => r.level), [
      SoilRecommendationLevel.required,
      SoilRecommendationLevel.required,
    ]);
  });

  test('primjenjuje podmetnuta pravila redom', () {
    const service = SoilRecommendationService(
      rules: [
        _FakeRule(SoilRecommendationType.fertilization),
        _FakeRule(SoilRecommendationType.irrigation),
      ],
    );

    final result = service.recommend(record(ph: 7));

    expect(result.map((r) => r.type), [
      SoilRecommendationType.fertilization,
      SoilRecommendationType.irrigation,
    ]);
    expect(result.first.reason, 'pH 7.0');
  });
}
