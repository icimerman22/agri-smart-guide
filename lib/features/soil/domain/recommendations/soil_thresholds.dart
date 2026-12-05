abstract final class SoilThresholds {
  static const double irrigationRequiredBelowMoisture = 20;
  static const double irrigationNotRequiredAboveMoisture = 30;

  /// Uključivo: pH 5,5 još traži kalcizaciju.
  static const double limingRequiredMaxPh = 5.5;

  static const double optimalMinPh = 6.0;
  static const double optimalMaxPh = 7.5;
}
