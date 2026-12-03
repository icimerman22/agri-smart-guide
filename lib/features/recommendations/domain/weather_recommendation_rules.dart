import 'rules/field_work_rule.dart';
import 'rules/frost_rule.dart';
import 'rules/irrigation_rule.dart';
import 'rules/spraying_rule.dart';
import 'weather_recommendation_rule.dart';

/// Registar pravila za preporuke prema vremenu.
///
/// Novo pravilo dodaje se kao nova klasa koja implementira
/// [WeatherRecommendationRule] i jedan redak u ovom popisu. Postojeća
/// pravila, servis i zaslon pritom se ne mijenjaju.
const List<WeatherRecommendationRule> weatherRecommendationRules = [
  SprayingRule(),
  IrrigationRule(),
  FrostRule(),
  FieldWorkRule(),
];
