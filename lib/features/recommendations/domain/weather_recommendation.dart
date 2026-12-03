/// Poljoprivredna aktivnost na koju se preporuka odnosi.
enum RecommendationActivity {
  spraying('Prskanje'),
  irrigation('Navodnjavanje'),
  frostProtection('Zaštita od mraza'),
  fieldWork('Radovi na otvorenom');

  const RecommendationActivity(this.label);

  /// Naziv aktivnosti za prikaz korisniku.
  final String label;
}

/// Koliko je aktivnost tog dana preporučljiva.
///
/// Redoslijed je od najvažnijeg prema najmanje važnom, pa se preporuke
/// mogu sortirati po [index] (upozorenja prva).
enum RecommendationLevel {
  avoid('Ne preporučuje se'),
  caution('Oprez'),
  favorable('Povoljno');

  const RecommendationLevel(this.label);

  /// Oznaka razine za prikaz korisniku.
  final String label;
}

/// Jedna preporuka za jedan dan, rezultat jednog pravila.
class WeatherRecommendation {
  const WeatherRecommendation({
    required this.date,
    required this.activity,
    required this.level,
    required this.message,
    required this.reason,
    this.basedOnIncompleteData = false,
  });

  final DateTime date;
  final RecommendationActivity activity;
  final RecommendationLevel level;

  /// Kratka uputa, npr. "Odgodite prskanje".
  final String message;

  /// Razlog iz prognoze, npr. "Očekuje se 8.4 mm oborina."
  final String reason;

  /// True kada je preporuka donesena bez dijela potrebnih podataka, pa je
  /// korisnik treba uzeti s rezervom (prikaz je posebno označava).
  final bool basedOnIncompleteData;

  @override
  bool operator ==(Object other) =>
      other is WeatherRecommendation &&
      other.date == date &&
      other.activity == activity &&
      other.level == level &&
      other.message == message &&
      other.reason == reason &&
      other.basedOnIncompleteData == basedOnIncompleteData;

  @override
  int get hashCode => Object.hash(
    date,
    activity,
    level,
    message,
    reason,
    basedOnIncompleteData,
  );

  @override
  String toString() =>
      'WeatherRecommendation(${activity.name}, ${level.name}, $message)';
}
