import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../../../shared/formatters/date_format.dart';
import '../../../shared/models/farm_task.dart';
import '../domain/task_repository.dart';
import 'activity_month_calendar.dart';

class ActivityCalendarScreen extends StatefulWidget {
  const ActivityCalendarScreen({
    super.key,
    this.parcelId,
    required this.repository,
    required this.ownerId,
  });

  final String? parcelId;
  final TaskRepository repository;
  final String ownerId;

  @override
  State<ActivityCalendarScreen> createState() => _ActivityCalendarScreenState();
}

class _ActivityCalendarScreenState extends State<ActivityCalendarScreen> {
  late final _today = _currentCalendarDate();
  late DateTime _selectedDate = _today;
  late var _tasksByDate = _watchTasksByDate();

  DateTime _currentCalendarDate() {
    final now = DateTime.now();
    return DateTime.utc(now.year, now.month, now.day);
  }

  Stream<Map<DateTime, List<FarmTask>>> _watchTasksByDate() {
    return widget.repository.watchTasks(widget.ownerId).map((tasks) {
      final byDate = <DateTime, List<FarmTask>>{};
      for (final task in tasks) {
        if (widget.parcelId != null && task.parcelId != widget.parcelId) {
          continue;
        }
        byDate.putIfAbsent(task.dueDate, () => []).add(task);
      }
      return byDate;
    });
  }

  @override
  void didUpdateWidget(ActivityCalendarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.parcelId != oldWidget.parcelId ||
        widget.ownerId != oldWidget.ownerId ||
        widget.repository != oldWidget.repository) {
      _tasksByDate = _watchTasksByDate();
    }
  }

  Widget _buildSchedule(
    BuildContext context,
    AsyncSnapshot<Map<DateTime, List<FarmTask>>> snapshot,
  ) {
    final isLoading = snapshot.connectionState == ConnectionState.waiting;
    final byDate = isLoading ? null : snapshot.data;
    final tasks = byDate?[_selectedDate] ?? const <FarmTask>[];

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: AppSpace.page,
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: ActivityMonthCalendar(
                        today: _today,
                        selectedDate: _selectedDate,
                        hasTasks: (date) => byDate?.containsKey(date) ?? false,
                        onDateSelected: (date) =>
                            setState(() => _selectedDate = date),
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    Text(
                      'Odabrani datum • ${formatShortDate(_selectedDate)}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpace.md),
                  ],
                ),
              ),
              _buildTasks(isLoading, snapshot.hasError, tasks),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTasks(bool isLoading, bool hasError, List<FarmTask> tasks) {
    if (isLoading) {
      return const SliverToBoxAdapter(
        child: Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Učitavanje zadataka',
          ),
        ),
      );
    }
    if (hasError) {
      return SliverToBoxAdapter(
        child: Column(
          children: [
            const Text(
              'Učitavanje zadataka nije uspjelo.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.sm),
            AppButton(
              variant: AppButtonVariant.secondary,
              onPressed: () =>
                  setState(() => _tasksByDate = _watchTasksByDate()),
              text: 'Pokušaj ponovno',
            ),
          ],
        ),
      );
    }
    if (tasks.isEmpty) {
      return const SliverToBoxAdapter(
        child: Text(
          'Nema planiranih aktivnosti za ovaj datum.',
          textAlign: TextAlign.center,
        ),
      );
    }
    return SliverList.builder(
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        final task = tasks[index];
        return AppCard(
          padding: EdgeInsets.zero,
          child: ListTile(
            title: Text(task.title),
            subtitle: Text(task.isCompleted ? 'Izvršen' : 'Neizvršen'),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Localizations.override(
      context: context,
      locale: const Locale('hr'),
      delegates: GlobalMaterialLocalizations.delegates,
      child: Scaffold(
        appBar: const AppTopBar(title: 'Kalendar aktivnosti'),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 452),
              child: StreamBuilder<Map<DateTime, List<FarmTask>>>(
                stream: _tasksByDate,
                builder: _buildSchedule,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
