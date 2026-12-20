import '../../../shared/models/farm_task.dart';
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

  static const unknownCrop = 'Nepoznata kultura';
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
