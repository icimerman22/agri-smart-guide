
class YieldSummary {
  const YieldSummary({
    this.cropId,
    this.parcelId,
    required this.totalQuantityKg,
    required this.areaHa,
  });

  final String? cropId;
  final String? parcelId;
  final double totalQuantityKg;
  final double? areaHa;

  double get totalQuantityTonnes => totalQuantityKg / 1000;

  bool get hasArea => areaHa != null && areaHa! > 0;

  double? get yieldTonnesPerHa {
    if (!hasArea) {
      return null;
    }

    return totalQuantityTonnes / areaHa!;
  }
}

class YieldOverview {
  const YieldOverview({
    required this.byCrop,
    required this.byParcel,
    required this.byCropAndParcel,
    required this.totalQuantityKg,
  });

  final List<YieldSummary> byCrop;
  final List<YieldSummary> byParcel;
  final List<YieldSummary> byCropAndParcel;
  final double totalQuantityKg;

  double get totalQuantityTonnes => totalQuantityKg / 1000;

  bool get isEmpty => byParcel.isEmpty;
}
