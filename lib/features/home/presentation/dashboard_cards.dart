import 'package:flutter/material.dart';

import '../../../shared/widgets/app_components.dart';
import '../../weather/domain/weather_code_mapper.dart';
import '../../weather/domain/weather_model.dart';
import '../domain/dashboard_overview.dart';

/// Ključevi za widget testove kartica početne ploče.
abstract final class DashboardKeys {
  static const forecastDays = Key('dashboard-forecast-days');
}

abstract final class DashboardFormat {
  static const _weekdays = ['Pon', 'Uto', 'Sri', 'Čet', 'Pet', 'Sub', 'Ned'];

  static String weekday(DateTime d) => _weekdays[d.weekday - 1];

  /// "Danas", "Sutra" ili npr. "Pon 22.12." za rok zadatka.
  static String dueLabel(DateTime due, DateTime now) {
    final days = DateTime.utc(
      due.year,
      due.month,
      due.day,
    ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
    return switch (days) {
      0 => 'Danas',
      1 => 'Sutra',
      _ => '${weekday(due)} ${due.day}.${due.month}.',
    };
  }
}

/// Prognoza za sljedeća tri dana, prikazuje se unutar kartice vremena.
class ForecastDaysRow extends StatelessWidget {
  const ForecastDaysRow({super.key, required this.forecast, this.now});

  final WeatherForecast forecast;

  /// Za testove; inače trenutačno vrijeme.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final days = DashboardOverview.nextDays(forecast, now ?? DateTime.now());
    if (days.isEmpty) {
      return const Text(
        'Prognoza za sljedeće dane nije dostupna.',
        key: DashboardKeys.forecastDays,
      );
    }
    final theme = Theme.of(context);
    return Row(
      key: DashboardKeys.forecastDays,
      children: [
        for (final day in days)
          Expanded(
            child: Semantics(
              label:
                  '${DashboardFormat.weekday(day.date)}: '
                  '${WeatherCodeMapper.describe(day.weatherCode)}',
              child: Column(
                children: [
                  Text(
                    DashboardFormat.weekday(day.date),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: DefaultTextStyle.of(context).style.color,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Icon(WeatherCodeMapper.iconFor(day.weatherCode), size: 26),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    '${day.maxTemperature.round()}° / '
                    '${day.minTemperature.round()}°',
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
