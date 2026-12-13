import '../../../../../shared/formatters/decimal_format.dart';
import '../../soil_record.dart';
import '../soil_recommendation.dart';
import '../soil_recommendation_rule.dart';
import '../soil_thresholds.dart';

class SoilIrrigationRule extends SoilRecommendationRule {
  const SoilIrrigationRule();

  @override
  SoilRecommendationType get type => SoilRecommendationType.irrigation;

  @override
  SoilRecommendation evaluate(SoilRecord record) {
    final moisture = record.moisturePercent;
    final value = formatDecimal(moisture);
    final low = formatDecimal(SoilThresholds.irrigationRequiredBelowMoisture);
    final high = formatDecimal(
      SoilThresholds.irrigationNotRequiredAboveMoisture,
    );

    if (moisture < SoilThresholds.irrigationRequiredBelowMoisture) {
      return _recommend(
        SoilRecommendationLevel.required,
        'Navodnjavanje je potrebno.',
        'Vlažnost tla $value % je ispod $low %.',
      );
    }
    if (moisture <= SoilThresholds.irrigationNotRequiredAboveMoisture) {
      return _recommend(
        SoilRecommendationLevel.monitor,
        'Navodnjavanje zasad nije potrebno, pratite vlažnost.',
        'Vlažnost tla $value % je između $low i $high %.',
      );
    }
    return _recommend(
      SoilRecommendationLevel.notRequired,
      'Navodnjavanje nije potrebno.',
      'Vlažnost tla $value % je iznad $high %.',
    );
  }

  SoilRecommendation _recommend(
    SoilRecommendationLevel level,
    String message,
    String reason,
  ) {
    return SoilRecommendation(
      type: type,
      level: level,
      message: message,
      reason: reason,
    );
  }
}
