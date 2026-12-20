import '../../../shared/models/farm_task.dart';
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
}
