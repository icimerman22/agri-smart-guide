import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_components.dart';
import 'package:flutter/material.dart';

import '../../../shared/formatters/date_format.dart';
import '../../../shared/models/farm_task.dart';
import '../../auth/domain/auth_service.dart';
import '../domain/task_repository.dart';
import 'activity_calendar_screen.dart';
import 'task_form_screen.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({
    super.key,
    this.parcelId,
    this.todayRequest = 0,
    required this.authService,
    required this.ownerId,
    required this.repository,
  });

  final String? parcelId;
  final int todayRequest;
  final AuthService authService;
  final String ownerId;
  final TaskRepository repository;

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  late Stream<List<FarmTask>> _tasks = widget.repository.watchTasks(
    widget.ownerId,
  );
  late int filter = widget.todayRequest > 0 ? 1 : 0;
  @override
  void didUpdateWidget(TaskListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.todayRequest != oldWidget.todayRequest) filter = 1;
  }

  final _savingTasks = <String>{};

  bool get _hasSession => widget.authService.currentUser?.uid == widget.ownerId;

  void _openForm({FarmTask? task}) {
    if (!_hasSession) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TaskFormScreen(
          parcelId: widget.parcelId,
          ownerId: widget.ownerId,
          taskToEdit: task,
          onSave: (edited) async {
            if (!mounted || !_hasSession) {
              throw const AuthException('no-current-user');
            }
            if (task == null) {
              await widget.repository.createTask(edited);
            } else {
              await widget.repository.updateTask(edited);
            }
          },
        ),
      ),
    );
  }

  Future<void> _writeTask(
    FarmTask task,
    Future<void> Function() write,
    String error,
  ) async {
    if (!_hasSession || _savingTasks.contains(task.id)) return;

    setState(() => _savingTasks.add(task.id));
    try {
      await write();
    } catch (_) {
      if (mounted && _hasSession) {
        ScaffoldMessenger.of(context)
          ..removeCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error)));
      }
    } finally {
      if (mounted) setState(() => _savingTasks.remove(task.id));
    }
  }

  Future<void> _confirmDelete(FarmTask task) async {
    final confirmed = await confirmDeletion(
      context,
      'Brisanje zadatka',
      'Želite li obrisati zadatak "${task.title}"?',
    );
    if (!mounted || confirmed != true) return;

    await _writeTask(
      task,
      () => widget.repository.deleteTask(task),
      'Brisanje zadatka nije uspjelo.',
    );
  }

  Widget _buildList(List<FarmTask> items) {
    if (items.isEmpty) {
      return const AppMessage('Nemate dodanih zadataka.');
    }

    return ListView.builder(
      padding: const EdgeInsets.only(
        top: AppSpace.sm,
        bottom: AppSpace.listBottom,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final task = items[index];
        final date = formatShortDate(task.dueDate);
        final isSaving = _savingTasks.contains(task.id);
        final status = isSaving
            ? 'Spremanje…'
            : task.isCompleted
            ? 'Izvršen'
            : 'Neizvršen';
        return AppCard(
          padding: EdgeInsets.zero,
          margin: AppSpace.tile,
          child: ListTile(
            leading: Tooltip(
              message: task.isCompleted
                  ? 'Poništi izvršenje'
                  : 'Označi izvršenim',
              child: Checkbox(
                value: task.isCompleted,
                onChanged: isSaving
                    ? null
                    : (value) => _writeTask(
                        task,
                        () => widget.repository.setTaskCompleted(
                          task,
                          value == true,
                        ),
                        'Promjena statusa zadatka nije uspjela.',
                      ),
              ),
            ),
            title: Text(task.title),
            subtitle: Text(
              task.description.isEmpty
                  ? '$date • $status'
                  : '$date • $status\n${task.description}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            isThreeLine: task.description.isNotEmpty,
            onTap: isSaving ? null : () => _openForm(task: task),
            trailing: IconButton(
              icon: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.error,
              ),
              tooltip: 'Obriši zadatak',
              onPressed: isSaving ? null : () => _confirmDelete(task),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasSession) {
      return const Scaffold(
        body: Center(child: Text('Korisnik nije prijavljen.')),
      );
    }

    return Scaffold(
      appBar: AppTopBar(
        title: 'Moji zadaci',
        actions: [
          Tooltip(
            message: 'Kalendar aktivnosti',
            child: TextButton.icon(
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('Kalendar'),

              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ActivityCalendarScreen(
                    parcelId: widget.parcelId,
                    repository: widget.repository,
                    ownerId: widget.ownerId,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<FarmTask>>(
        stream: _tasks,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppLoading();
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Učitavanje zadataka nije uspjelo.'),
                  AppButton(
                    variant: AppButtonVariant.secondary,
                    onPressed: () => setState(() {
                      _tasks = widget.repository.watchTasks(widget.ownerId);
                    }),
                    text: 'Pokušaj ponovno',
                  ),
                ],
              ),
            );
          }
          final now = DateTime.now();
          final today = DateTime.utc(now.year, now.month, now.day);
          final items = (snapshot.data ?? const <FarmTask>[]).where((task) {
            if (widget.parcelId != null && task.parcelId != widget.parcelId) {
              return false;
            }
            return switch (filter) {
              1 => task.dueDate == today,
              2 => task.dueDate.isAfter(today) && !task.isCompleted,
              3 => task.isCompleted,
              _ => true,
            };
          }).toList();
          const labels = ['Svi', 'Danas', 'Nadolazeći', 'Dovršeni'];
          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
                child: Row(
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpace.sm),
                        child: ChoiceChip(
                          label: Text(labels[i]),
                          selected: filter == i,
                          onSelected: (_) => setState(() => filter = i),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty && filter != 0
                    ? const AppMessage('Nema zadataka za odabrani filtar.')
                    : _buildList(items),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openForm,
        tooltip: 'Dodaj zadatak',
        child: const Icon(Icons.add),
      ),
    );
  }
}
