import '../soil_record.dart';
import 'soil_recommendation.dart';
import 'soil_recommendation_rule.dart';
import 'soil_recommendation_rules.dart';

class SoilRecommendationService {
  const SoilRecommendationService({this.rules = soilRecommendationRules});

  final List<SoilRecommendationRule> rules;

  List<SoilRecommendation> recommend(SoilRecord? record) {
    if (record == null) return const [];
    return [for (final rule in rules) rule.evaluate(record)];
  }
}
