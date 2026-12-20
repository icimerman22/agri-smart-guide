import '../../../shared/models/farm_task.dart';
import '../../../shared/models/harvest.dart';
import '../../../shared/models/planting.dart';
import '../../plantings/domain/planting_stage.dart';
import '../../weather/domain/weather_model.dart';

/// Pravila za odabir podataka na početnoj nadzornoj ploči (ASG-21).
///
/// Sve su funkcije čiste: primaju podatke i "danas" pa se mogu testirati bez
/// Firebasea i bez ovisnosti o stvarnom satu.
abstract final class DashboardOverview {
  static const upcomingTaskDays = 7;
  static const forecastDays = 3;
  static const recentActivityLimit = 5;

  /// Zadaci s rokom od danas do uključivo šestog dana nakon danas.
  /// Nedovršeni idu prije dovršenih, a unutar toga po roku.
  static List<FarmTask> upcomingTasks(List<FarmTask> tasks, DateTime now) {
    final today = DateTime.utc(now.year, now.month, now.day);
    final end = today.add(const Duration(days: upcomingTaskDays));
    final result = tasks
        .where((t) => !t.dueDate.isBefore(today) && t.dueDate.isBefore(end))
        .toList();
    result.sort((a, b) {
      if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
      return a.dueAt.compareTo(b.dueAt);
    });
    return result;
  }

  /// Prognoza za sljedeća tri dana, ne računajući današnji.
  static List<DailyWeather> nextDays(WeatherForecast forecast, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final days =
        forecast.daily
            .where(
              (d) => DateTime(
                d.date.year,
                d.date.month,
                d.date.day,
              ).isAfter(today),
            )
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));
    return days.take(forecastDays).toList();
  }

  /// Kulture u uzgoju, iz aktivnih sadnji grupiranih po kulturi.
  static List<ActiveCrop> activeCrops(
    List<Planting> plantings,
    Map<String, String> cropNames,
  ) {
    final byCrop = <String, List<Planting>>{};
    for (final p in plantings.where((p) => p.status == PlantingStatus.active)) {
      byCrop.putIfAbsent(p.cropId, () => []).add(p);
    }
    final result = [
      for (final entry in byCrop.entries)
        ActiveCrop(
          name: cropNames[entry.key] ?? unknownCrop,
          plantingCount: entry.value.length,
          stage: entry.value.length == 1
              ? PlantingStage.labelOf(entry.value.single.stage)
              : null,
        ),
    ]..sort((a, b) => a.name.compareTo(b.name));
    return result;
  }

  /// Zadnjih pet aktivnosti korisnika: berbe, sadnje i dovršeni zadaci,
  /// od najnovije prema starijima.
  static List<RecentActivity> recentActivities({
    required List<Harvest> harvests,
    required List<Planting> plantings,
    required List<FarmTask> tasks,
    required Map<String, String> cropNames,
  }) {
    final cropOfPlanting = {for (final p in plantings) p.id: p.cropId};
    String cropName(String? cropId) => cropNames[cropId] ?? unknownCrop;
    final items = <RecentActivity>[
      for (final h in harvests)
        RecentActivity(
          type: ActivityType.harvest,
          date: h.harvestedAt.toDate(),
          title: 'Berba · ${cropName(cropOfPlanting[h.plantingId])}',
          detail: '${formatKg(h.quantityKg)} kg',
        ),
      for (final p in plantings)
        RecentActivity(
          type: ActivityType.planting,
          date: p.plantedAt.toDate(),
          title: 'Sadnja · ${cropName(p.cropId)}',
        ),
      for (final t in tasks.where((t) => t.isCompleted))
        RecentActivity(
          type: ActivityType.taskCompleted,
          date: (t.completedAt ?? t.updatedAt).toDate(),
          title: 'Dovršen zadatak · ${t.title}',
        ),
    ]..sort((a, b) => b.date.compareTo(a.date));
    return items.take(recentActivityLimit).toList();
  }

  static const unknownCrop = 'Nepoznata kultura';

  /// 12.0 -> "12", 12.5 -> "12,5" (hrvatski decimalni zarez).
  static String formatKg(double value) {
    final text = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
    return text.replaceAll('.', ',');
  }
}

class ActiveCrop {
  const ActiveCrop({
    required this.name,
    required this.plantingCount,
    this.stage,
  });

  final String name;
  final int plantingCount;

  /// Faza rasta; postoji samo kad kultura ima jednu sadnju.
  final String? stage;
}

enum ActivityType { harvest, planting, taskCompleted }

class RecentActivity {
  const RecentActivity({
    required this.type,
    required this.date,
    required this.title,
    this.detail,
  });

  final ActivityType type;
  final DateTime date;
  final String title;
  final String? detail;
}
