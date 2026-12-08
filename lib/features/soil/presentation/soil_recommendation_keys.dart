import 'package:flutter/foundation.dart';

import '../domain/recommendations/soil_recommendation.dart';

abstract final class SoilRecommendationKeys {
  static const section = ValueKey('soilRecommendationsSection');
  static const empty = ValueKey('soilRecommendationsEmpty');
  static const error = ValueKey('soilRecommendationsError');
  static const measuredAt = ValueKey('soilRecommendationsMeasuredAt');

  static ValueKey<String> item(SoilRecommendationType type) =>
      ValueKey('soilRecommendation-${type.name}');
}
