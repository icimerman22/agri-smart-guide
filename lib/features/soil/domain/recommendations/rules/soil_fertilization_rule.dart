import '../../../../../shared/formatters/decimal_format.dart';
import '../../soil_record.dart';
import '../soil_recommendation.dart';
import '../soil_recommendation_rule.dart';
import '../soil_thresholds.dart';

class SoilFertilizationRule extends SoilRecommendationRule {
  const SoilFertilizationRule();

  @override
  SoilRecommendationType get type => SoilRecommendationType.fertilization;

  @override
  SoilRecommendation evaluate(SoilRecord record) {
    final ph = record.ph;
    final value = _format(ph);
    final liming = _format(SoilThresholds.limingRequiredMaxPh);
    final optimalMin = _format(SoilThresholds.optimalMinPh);
    final optimalMax = _format(SoilThresholds.optimalMaxPh);

    if (ph <= SoilThresholds.limingRequiredMaxPh) {
      return _recommend(
        SoilRecommendationLevel.required,
        'Kiselo tlo, preporučuje se kalcizacija. '
            'Za dozu vapna napravite laboratorijsku analizu tla.',
        'pH $value je $liming ili niži.',
      );
    }
    if (ph < SoilThresholds.optimalMinPh) {
      return _recommend(
        SoilRecommendationLevel.monitor,
        'Umjereno kiselo tlo. Pratite pH i razmotrite kalcizaciju '
            'nakon laboratorijske analize.',
        'pH $value je između $liming i $optimalMin.',
      );
    }
    if (ph <= SoilThresholds.optimalMaxPh) {
      return _recommend(
        SoilRecommendationLevel.notRequired,
        'pH je optimalan za većinu kultura. '
            'Gnojite prema potrebama kulture.',
        'pH $value je u optimalnom rasponu $optimalMin – $optimalMax.',
      );
    }
    return _recommend(
      SoilRecommendationLevel.monitor,
      'Alkalno tlo, kalcizacija nije potrebna. Moguća je slabija '
          'dostupnost mikroelemenata (Fe, Zn, Mn, B).',
      'pH $value je iznad $optimalMax.',
    );
  }

  static String _format(double value) =>
      formatDecimal(value, minFractionDigits: 1);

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
