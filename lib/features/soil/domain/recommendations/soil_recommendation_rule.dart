import '../soil_record.dart';
import 'soil_recommendation.dart';

abstract class SoilRecommendationRule {
  const SoilRecommendationRule();

  SoilRecommendationType get type;

  SoilRecommendation evaluate(SoilRecord record);
}
