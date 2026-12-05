import 'rules/soil_fertilization_rule.dart';
import 'rules/soil_irrigation_rule.dart';
import 'soil_recommendation_rule.dart';

/// Redoslijed je redoslijed prikaza.
const List<SoilRecommendationRule> soilRecommendationRules = [
  SoilIrrigationRule(),
  SoilFertilizationRule(),
];
