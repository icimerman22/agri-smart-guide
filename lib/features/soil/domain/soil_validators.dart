abstract final class SoilValidators {
  static const double minPh = 0;
  static const double maxPh = 14;
  static const double minMoisturePercent = 0;
  static const double maxMoisturePercent = 100;

  static double? parseNumber(String? value) {
    if (value == null) return null;
    return double.tryParse(value.trim().replaceAll(',', '.'));
  }

  static bool isValidPh(double ph) => ph.isFinite && ph >= minPh && ph <= maxPh;

  static bool isValidMoisture(double moisturePercent) =>
      moisturePercent.isFinite &&
      moisturePercent >= minMoisturePercent &&
      moisturePercent <= maxMoisturePercent;

  static String? ph(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Unesite pH vrijednost tla.';
    }
    final ph = parseNumber(value);
    if (ph == null || !ph.isFinite) {
      return 'Unesite valjanu pH vrijednost.';
    }
    if (!isValidPh(ph)) {
      return 'pH vrijednost mora biti između 0 i 14.';
    }
    return null;
  }

  static String? moisture(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Unesite vlažnost tla.';
    }
    final moisture = parseNumber(value);
    if (moisture == null || !moisture.isFinite) {
      return 'Unesite valjanu vrijednost vlažnosti.';
    }
    if (!isValidMoisture(moisture)) {
      return 'Vlažnost mora biti između 0 i 100 %.';
    }
    return null;
  }
}
