import 'package:flutter/material.dart';

import '../../../shared/models/crop.dart';
import '../../../shared/models/planting.dart';
import '../../../shared/widgets/app_components.dart';
import '../../crops/domain/crop_catalog_data_source.dart';
import '../../plantings/domain/planting_repository.dart';
import '../../weather/domain/weather_code_mapper.dart';
import '../../weather/domain/weather_model.dart';
import '../domain/dashboard_overview.dart';

/// Ključevi za widget testove kartica početne ploče.
abstract final class DashboardKeys {
  static const activeCrops = Key('dashboard-active-crops');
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

  static String plantings(int count) =>
      count % 10 == 1 && count % 100 != 11 ? '$count sadnja' : '$count sadnje';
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

/// Kartica s kulturama koje su trenutačno u uzgoju (ASG-136).
class ActiveCropsCard extends StatefulWidget {
  const ActiveCropsCard({
    super.key,
    required this.ownerId,
    required this.plantingRepository,
    required this.cropDataSource,
    required this.onOpen,
  });

  final String ownerId;
  final PlantingRepository plantingRepository;
  final CropCatalogDataSource cropDataSource;

  /// Otvara "Moje sadnje".
  final VoidCallback onOpen;

  static const maxRows = 4;

  @override
  State<ActiveCropsCard> createState() => _ActiveCropsCardState();
}

class _ActiveCropsCardState extends State<ActiveCropsCard> {
  late Stream<List<Planting>> plantings = _watch();
  late final Future<List<Crop>> catalog = widget.cropDataSource.loadCrops();

  Stream<List<Planting>> _watch() =>
      widget.plantingRepository.watchPlantings(widget.ownerId);

  @override
  Widget build(BuildContext context) {
    return Column(
      key: DashboardKeys.activeCrops,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(
          'Aktivne kulture',
          action: TextButton(
            onPressed: widget.onOpen,
            child: const Text('Moje sadnje'),
          ),
        ),
        AppCard(
          margin: EdgeInsets.zero,
          onTap: widget.onOpen,
          child: FutureBuilder<List<Crop>>(
            future: catalog,
            builder: (context, crops) => StreamBuilder<List<Planting>>(
              stream: plantings,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return AppMessage(
                    'Kulture nisu dostupne.',
                    retry: () => setState(() => plantings = _watch()),
                  );
                }
                if (!snapshot.hasData ||
                    crops.connectionState != ConnectionState.done) {
                  return const AppLoading();
                }
                final items = DashboardOverview.activeCrops(
                  snapshot.requireData,
                  cropNamesOf(crops.data),
                );
                if (items.isEmpty) {
                  return const AppMessage(
                    'Trenutačno nema kultura u uzgoju.',
                    icon: Icons.grass,
                  );
                }
                return Column(
                  children: [
                    for (final crop in items.take(ActiveCropsCard.maxRows))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        leading: Icon(
                          Icons.eco_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        title: Text(crop.name),
                        subtitle: Text(
                          crop.stage ??
                              DashboardFormat.plantings(crop.plantingCount),
                        ),
                      ),
                    if (items.length > ActiveCropsCard.maxRows)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'i još ${items.length - ActiveCropsCard.maxRows}',
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Katalog koji se nije uspio učitati ne ruši karticu: kulture se tada
/// prikazuju kao "Nepoznata kultura".
Map<String, String> cropNamesOf(List<Crop>? crops) => {
  for (final crop in crops ?? const <Crop>[]) crop.id: crop.name,
};
