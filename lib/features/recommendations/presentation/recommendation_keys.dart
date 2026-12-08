import 'package:flutter/foundation.dart';

import '../domain/weather_recommendation.dart';

abstract final class RecommendationKeys {
  static const section = ValueKey('recommendationsSection');
  static const empty = ValueKey('recommendationsEmpty');

  static ValueKey<String> day(DateTime date) =>
      ValueKey('recommendationDay-${_dateId(date)}');

  static ValueKey<String> item(
    DateTime date,
    RecommendationActivity activity,
  ) => ValueKey('recommendation-${_dateId(date)}-${activity.name}');

  static ValueKey<String> incomplete(
    DateTime date,
    RecommendationActivity activity,
  ) => ValueKey('recommendationIncomplete-${_dateId(date)}-${activity.name}');

  static String _dateId(DateTime date) =>
      '${date.year}-${date.month}-${date.day}';
}
