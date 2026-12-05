enum SoilRecommendationType {
  irrigation('Navodnjavanje'),
  fertilization('Gnojidba');

  const SoilRecommendationType(this.label);

  final String label;
}

enum SoilRecommendationLevel {
  required('Potrebno'),
  monitor('Pratiti'),
  notRequired('Nije potrebno');

  const SoilRecommendationLevel(this.label);

  final String label;
}

class SoilRecommendation {
  const SoilRecommendation({
    required this.type,
    required this.level,
    required this.message,
    required this.reason,
  });

  final SoilRecommendationType type;
  final SoilRecommendationLevel level;
  final String message;
  final String reason;

  @override
  bool operator ==(Object other) =>
      other is SoilRecommendation &&
      other.type == type &&
      other.level == level &&
      other.message == message &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(type, level, message, reason);

  @override
  String toString() => 'SoilRecommendation(${type.name}, ${level.name})';
}
