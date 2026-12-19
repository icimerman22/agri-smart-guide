
import '../../../shared/models/harvest.dart';
import '../../../shared/models/planting.dart';
import 'yield_summary.dart';

class YieldService {
  const YieldService();

  YieldOverview calculate({
    required List<Harvest> harvests,
    required List<Planting> plantings,
    required String ownerId,
    required DateTime from,
    required DateTime to,
  }) {
    final start = DateTime(from.year, from.month, from.day);

    final endExclusive = DateTime(
      to.year,
      to.month,
      to.day + 1,
    );

    if (!start.isBefore(endExclusive)) {
      throw ArgumentError('Odabrano razdoblje nije valjano.');
    }

    final plantingsById = {
      for (final planting in plantings)
        if (planting.ownerId == ownerId)
          planting.id: planting,
    };

    final filteredHarvests = harvests.where((harvest) {
      final date = harvest.harvestedAt.toDate();

      return harvest.ownerId == ownerId &&
          !date.isBefore(start) &&
          date.isBefore(endExclusive);
    }).toList();

    final cropGroups = <String?, List<Harvest>>{};
    final parcelGroups = <String, List<Harvest>>{};
    final combinedGroups = <(String?, String), List<Harvest>>{};

    for (final harvest in filteredHarvests) {
      final planting = plantingsById[harvest.plantingId];
      final cropId = planting?.cropId;
      final parcelId = harvest.parcelId;

      cropGroups
          .putIfAbsent(cropId, () => [])
          .add(harvest);

      parcelGroups
          .putIfAbsent(parcelId, () => [])
          .add(harvest);

      combinedGroups
          .putIfAbsent((cropId, parcelId), () => [])
          .add(harvest);
    }

    return YieldOverview(
      byCrop: List.unmodifiable(
        cropGroups.entries.map(
              (entry) => _summarize(
            entry.value,
            cropId: entry.key,
          ),
        ),
      ),
      byParcel: List.unmodifiable(
        parcelGroups.entries.map(
              (entry) => _summarize(
            entry.value,
            parcelId: entry.key,
          ),
        ),
      ),
      byCropAndParcel: List.unmodifiable(
        combinedGroups.entries.map(
              (entry) => _summarize(
            entry.value,
            cropId: entry.key.$1,
            parcelId: entry.key.$2,
          ),
        ),
      ),
      totalQuantityKg: filteredHarvests.fold<double>(
        0,
            (sum, harvest) => sum + harvest.quantityKg,
      ),
    );
  }

  YieldSummary _summarize(
      List<Harvest> harvests, {
        String? cropId,
        String? parcelId,
      }) {
    final totalQuantityKg = harvests.fold<double>(
      0,
          (sum, harvest) => sum + harvest.quantityKg,
    );

    final latestHarvestByParcel = <String, Harvest>{};

    for (final harvest in harvests) {
      final previous = latestHarvestByParcel[harvest.parcelId];

      if (previous == null || _isNewer(harvest, previous)) {
        latestHarvestByParcel[harvest.parcelId] = harvest;
      }
    }

    double totalAreaHa = 0;
    bool hasMissingArea = false;

    for (final harvest in latestHarvestByParcel.values) {
      final area = harvest.areaHaAtHarvest;

      if (!area.isFinite || area <= 0) {
        hasMissingArea = true;
      } else {
        totalAreaHa += area;
      }
    }

    return YieldSummary(
      cropId: cropId,
      parcelId: parcelId,
      totalQuantityKg: totalQuantityKg,
      areaHa: hasMissingArea || totalAreaHa <= 0
          ? null
          : totalAreaHa,
    );
  }

  bool _isNewer(Harvest current, Harvest previous) {
    final dateComparison =
    current.harvestedAt.compareTo(previous.harvestedAt);

    if (dateComparison != 0) {
      return dateComparison > 0;
    }

    final createdComparison =
    current.createdAt.compareTo(previous.createdAt);

    if (createdComparison != 0) {
      return createdComparison > 0;
    }

    return current.id.compareTo(previous.id) > 0;
  }
}
