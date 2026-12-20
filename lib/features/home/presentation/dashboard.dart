import 'package:flutter/material.dart';
import '../../../app/app_dependencies.dart';
import '../../../shared/models/farm_task.dart';
import '../../../shared/widgets/app_components.dart';
import '../../weather/domain/weather_model.dart';
import '../../weather/domain/weather_code_mapper.dart';
import '../../recommendations/domain/weather_recommendation_service.dart';
import '../domain/dashboard_overview.dart';
import 'dashboard_cards.dart';
import 'latest_value_stream.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({
    super.key,
    required this.dependencies,
    required this.uid,
    required this.name,
    required this.forecast,
    required this.location,
    required this.onWeather,
    required this.onRefresh,
    required this.onToday,
    required this.onPlot,
    required this.onTask,
    required this.onNote,
    required this.onPlantings,
    required this.onHarvests,
    required this.onTasks,
  });
  final AppDependencies dependencies;
  final String uid, location, name;
  final Future<WeatherForecast>? forecast;
  final VoidCallback onWeather, onRefresh, onToday, onPlot, onTask, onNote;

  /// ASG-21: otvaranje "Moje sadnje", popisa berbi i kartice Zadaci.
  final VoidCallback onPlantings, onHarvests, onTasks;
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  // ASG-21: kartica zadataka i kartica nedavnih aktivnosti dijele jednu
  // pretplatu na zadatke.
  late var taskFeed = LatestValueStream(
    widget.dependencies.taskRepository.watchTasks(widget.uid),
  );
  Stream<List<FarmTask>> get tasks => taskFeed.stream;
  final saving = <String>{};

  void reloadTasks() => setState(() {
    taskFeed.dispose();
    taskFeed = LatestValueStream(
      widget.dependencies.taskRepository.watchTasks(widget.uid),
    );
  });

  @override
  void dispose() {
    taskFeed.dispose();
    super.dispose();
  }

  Future<void> toggle(FarmTask task) async {
    if (saving.contains(task.id) ||
        widget.dependencies.authService.currentUser?.uid != widget.uid) {
      return;
    }
    setState(() => saving.add(task.id));
    try {
      await widget.dependencies.taskRepository.setTaskCompleted(
        task,
        !task.isCompleted,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Promjena statusa nije uspjela.')),
        );
      }
    } finally {
      if (mounted) setState(() => saving.remove(task.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    const days = [
      'Ponedjeljak',
      'Utorak',
      'Srijeda',
      'Četvrtak',
      'Petak',
      'Subota',
      'Nedjelja',
    ];
    final greeting = now.hour < 10
        ? 'Dobro jutro'
        : now.hour < 18
        ? 'Dobar dan'
        : 'Dobra večer';
    return ListView(
      padding: AppSpace.page,
      children: [
        Text(
          '${days[now.weekday - 1]}, ${now.day}. ${now.month}. ${now.year}.',
          style: theme.textTheme.bodyMedium,
        ),
        Text(
          widget.name.isEmpty ? '$greeting!' : '$greeting, ${widget.name}!',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        FutureBuilder<WeatherForecast>(
          future: widget.forecast,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return AppCard(
                child: AppMessage(
                  'Prognoza trenutačno nije dostupna.',
                  icon: Icons.cloud_off_outlined,
                  retry: widget.onRefresh,
                ),
              );
            }
            if (snapshot.connectionState != ConnectionState.done ||
                !snapshot.hasData) {
              return const SizedBox(height: 120, child: AppLoading());
            }
            return _WeatherCard(
              snapshot.requireData,
              widget.location,
              widget.onWeather,
            );
          },
        ),
        SectionHeading(
          'Zadaci za 7 dana',
          action: TextButton(
            onPressed: widget.onToday,
            child: const Text('Prikaži sve'),
          ),
        ),
        AppCard(
          margin: EdgeInsets.zero,
          child: StreamBuilder<List<FarmTask>>(
            stream: tasks,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return AppMessage('Zadaci nisu dostupni.', retry: reloadTasks);
              }
              if (!snapshot.hasData) return const AppLoading();
              final today = DashboardOverview.upcomingTasks(
                snapshot.requireData,
                now,
              );
              if (today.isEmpty) {
                return const AppMessage(
                  'Nema zadataka u sljedećih 7 dana.',
                  icon: Icons.event_available_outlined,
                );
              }
              final done = today.where((t) => t.isCompleted).length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$done od ${today.length} dovršeno',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  LinearProgressIndicator(
                    value: done / today.length,
                    borderRadius: BorderRadius.circular(AppSpace.sm),
                    minHeight: 6,
                  ),
                  for (final t in today.take(5))
                    CheckboxListTile(
                      key: ValueKey(t.id),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        t.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.isCompleted
                            ? theme.textTheme.bodyMedium?.copyWith(
                                decoration: TextDecoration.lineThrough,
                              )
                            : null,
                      ),
                      subtitle: Text(DashboardFormat.dueLabel(t.dueDate, now)),
                      value: t.isCompleted,
                      onChanged: saving.contains(t.id)
                          ? null
                          : (_) => toggle(t),
                    ),
                ],
              );
            },
          ),
        ),
        ActiveCropsCard(
          ownerId: widget.uid,
          plantingRepository: widget.dependencies.plantingRepository,
          cropDataSource: widget.dependencies.cropDataSource,
          onOpen: widget.onPlantings,
        ),
        RecentActivityCard(
          ownerId: widget.uid,
          tasks: tasks,
          onRetryTasks: reloadTasks,
          plantingRepository: widget.dependencies.plantingRepository,
          harvestRepository: widget.dependencies.harvestRepository,
          cropDataSource: widget.dependencies.cropDataSource,
          onOpen: (type) => switch (type) {
            ActivityType.harvest => widget.onHarvests(),
            ActivityType.planting => widget.onPlantings(),
            ActivityType.taskCompleted => widget.onTasks(),
          },
        ),
        const SectionHeading('Brzi unos'),
        LayoutBuilder(
          builder: (context, box) {
            final compact =
                box.maxWidth < 300 ||
                MediaQuery.textScalerOf(context).scale(14) > 18;
            return Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: [
                for (final action in [
                  (Icons.add_location_alt_outlined, 'Parcela', widget.onPlot),
                  (Icons.add_task, 'Zadatak', widget.onTask),
                  (Icons.note_add_outlined, 'Bilješka', widget.onNote),
                ])
                  SizedBox(
                    width: compact
                        ? box.maxWidth
                        : (box.maxWidth - 2 * AppSpace.sm) / 3,
                    child: AppCard(
                      margin: EdgeInsets.zero,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpace.lg,
                        horizontal: AppSpace.xs,
                      ),
                      onTap: action.$3,
                      child: Column(
                        children: [
                          Icon(action.$1, color: theme.colorScheme.primary),
                          const SizedBox(height: AppSpace.sm),
                          Text(action.$2, style: theme.textTheme.labelLarge),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpace.xl),
      ],
    );
  }
}

class _WeatherCard extends StatelessWidget {
  const _WeatherCard(this.forecast, this.location, this.open);
  final WeatherForecast forecast;
  final String location;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final current = forecast.current;
    final day = forecast.daily
        .where((d) => DateUtils.isSameDay(d.date, DateTime.now()))
        .firstOrNull;
    final advice = const WeatherRecommendationService()
        .recommend(forecast)
        .where((d) => DateUtils.isSameDay(d.date, DateTime.now()))
        .firstOrNull
        ?.recommendations
        .firstOrNull;
    final metrics = [
      if (current.humidity != null)
        (Icons.water_drop_outlined, 'Vlaga', '${current.humidity} %'),
      if (current.windSpeed != null)
        (Icons.air, 'Vjetar', '${current.windSpeed!.round()} km/h'),
      if (day?.precipitationSum != null)
        (
          Icons.umbrella_outlined,
          'Oborine danas',
          '${day!.precipitationSum.toString().replaceAll('.', ',')} mm',
        ),
    ];
    return Material(
      color: colors.secondary,
      borderRadius: BorderRadius.circular(AppSpace.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: open,
        child: Padding(
          padding: AppSpace.page,
          child: IconTheme(
            data: IconThemeData(color: colors.onSecondary),
            child: DefaultTextStyle(
              style: theme.textTheme.bodyMedium!.copyWith(
                color: colors.onSecondary,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 18),
                      const SizedBox(width: AppSpace.xs),
                      Expanded(child: Text(location)),
                      const Icon(Icons.arrow_forward),
                    ],
                  ),
                  const SizedBox(height: AppSpace.md),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${current.temperature.round()} °C',
                          style: theme.textTheme.displaySmall?.copyWith(
                            color: colors.onSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Icon(
                        WeatherCodeMapper.iconFor(current.weatherCode),
                        size: 46,
                      ),
                    ],
                  ),
                  Text(WeatherCodeMapper.describe(current.weatherCode)),
                  if (metrics.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.sm),
                      child: Wrap(
                        spacing: AppSpace.lg,
                        runSpacing: AppSpace.sm,
                        children: [
                          for (final metric in metrics)
                            Semantics(
                              label: metric.$2,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(metric.$1, size: 18),
                                  const SizedBox(width: AppSpace.xs),
                                  Text(metric.$3),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSpace.md),
                  Divider(color: colors.onSecondary.withValues(alpha: .25)),
                  const SizedBox(height: AppSpace.sm),
                  ForecastDaysRow(forecast: forecast),
                  if (advice != null) ...[
                    const SizedBox(height: AppSpace.md),
                    Divider(color: colors.onSecondary.withValues(alpha: .25)),
                    const SizedBox(height: AppSpace.md),
                    Text(
                      '${advice.message}${advice.basedOnIncompleteData ? " (nepotpuni podaci)" : ""}',
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
