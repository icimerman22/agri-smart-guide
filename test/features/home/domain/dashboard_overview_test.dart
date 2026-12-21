import 'package:agri_smart_guide/features/home/domain/dashboard_overview.dart';
import 'package:agri_smart_guide/features/weather/domain/weather_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../dashboard_test_helpers.dart';

void main() {
  final now = DateTime(2026, 12, 20, 15, 30);

  group('upcomingTasks', () {
    test('keeps today and the next six days only', () {
      final result = DashboardOverview.upcomingTasks([
        task('yesterday', due: DateTime(2026, 12, 19)),
        task('today', due: DateTime(2026, 12, 20)),
        task('day6', due: DateTime(2026, 12, 26)),
        task('day7', due: DateTime(2026, 12, 27)),
      ], now);
      expect(result.map((t) => t.id), ['today', 'day6']);
    });

    test('puts open tasks before completed ones, then by due date', () {
      final result = DashboardOverview.upcomingTasks([
        task('doneToday', due: DateTime(2026, 12, 20), completed: true),
        task('later', due: DateTime(2026, 12, 23)),
        task('today', due: DateTime(2026, 12, 20)),
      ], now);
      expect(result.map((t) => t.id), ['today', 'later', 'doneToday']);
    });
  });

  group('nextDays', () {
    DailyWeather day(int d) => DailyWeather(
      date: DateTime(2026, 12, d),
      weatherCode: 0,
      maxTemperature: 5,
      minTemperature: -1,
    );
    WeatherForecast forecast(List<DailyWeather> days) => WeatherForecast(
      latitude: 0,
      longitude: 0,
      current: const CurrentWeather(temperature: 3, weatherCode: 0),
      daily: days,
    );

    test('returns the three days after today', () {
      final result = DashboardOverview.nextDays(
        forecast([day(20), day(21), day(22), day(23), day(24)]),
        now,
      );
      expect(result.map((d) => d.date.day), [21, 22, 23]);
    });

    test('returns fewer days when the forecast is short', () {
      expect(DashboardOverview.nextDays(forecast([day(20)]), now), isEmpty);
      expect(
        DashboardOverview.nextDays(forecast([day(20), day(21)]), now),
        hasLength(1),
      );
    });
  });

  group('activeCrops', () {
    test('groups active plantings by crop and skips completed ones', () {
      final result = DashboardOverview.activeCrops(
        [
          planting('a', cropId: 'tomato', stage: 'flowering'),
          planting('b', cropId: 'potato'),
          planting('c', cropId: 'potato'),
          planting('d', cropId: 'carrot', status: 'completed'),
        ],
        {'tomato': 'Rajčica', 'potato': 'Krumpir', 'carrot': 'Mrkva'},
      );
      expect(result.map((c) => c.name), ['Krumpir', 'Rajčica']);
      expect(result.first.plantingCount, 2);
      expect(result.first.stage, isNull);
      expect(result.last.stage, 'Cvatnja');
    });

    test('uses a placeholder when the crop is not in the catalog', () {
      final result = DashboardOverview.activeCrops([planting('a')], {});
      expect(result.single.name, DashboardOverview.unknownCrop);
    });
  });

  group('recentActivities', () {
    test('mixes harvests, plantings and completed tasks, newest first', () {
      final result = DashboardOverview.recentActivities(
        harvests: [
          harvest('h', plantingId: 'p', at: DateTime(2026, 12, 18), kg: 12.5),
        ],
        plantings: [planting('p', plantedAt: DateTime(2026, 9, 1))],
        tasks: [
          task(
            't',
            due: DateTime(2026, 12, 19),
            title: 'Zaliti',
            completed: true,
            completedAt: DateTime(2026, 12, 19, 8),
          ),
          task('open', due: DateTime(2026, 12, 20)),
        ],
        cropNames: {'tomato': 'Rajčica'},
      );
      expect(result.map((a) => a.title), [
        'Dovršen zadatak · Zaliti',
        'Berba · Rajčica',
        'Sadnja · Rajčica',
      ]);
      expect(result[1].detail, '12,5 kg');
      expect(result.map((a) => a.type), [
        ActivityType.taskCompleted,
        ActivityType.harvest,
        ActivityType.planting,
      ]);
    });

    test('returns at most five activities', () {
      final result = DashboardOverview.recentActivities(
        harvests: [
          for (var d = 1; d <= 7; d++)
            harvest('h$d', plantingId: 'x', at: DateTime(2026, 12, d)),
        ],
        plantings: const [],
        tasks: const [],
        cropNames: const {},
      );
      expect(result, hasLength(5));
      expect(result.first.date.day, 7);
    });
  });

  test('formatKg uses a decimal comma and drops trailing zeros', () {
    expect(DashboardOverview.formatKg(12), '12');
    expect(DashboardOverview.formatKg(12.5), '12,5');
    expect(DashboardOverview.formatKg(0.25), '0,25');
  });
}
