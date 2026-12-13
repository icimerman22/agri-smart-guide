import 'dart:async';

import 'package:agri_smart_guide/app/routes.dart';
import 'package:agri_smart_guide/features/auth/domain/auth_service.dart';
import 'package:agri_smart_guide/features/tasks/presentation/activity_calendar_screen.dart';
import 'package:agri_smart_guide/shared/formatters/date_format.dart';
import 'package:agri_smart_guide/shared/models/farm_task.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/auth_test_helpers.dart';
import '../../../support/fake_auth_service.dart';
import '../../../support/fake_task_repository.dart';

const _ownerId = 'alice';
const _user = AuthUser(uid: _ownerId, email: 'alice@example.com');
const _emptyCalendar = 'Nema planiranih aktivnosti za ovaj datum.';

class _ControlledTaskRepository extends FakeTaskRepository {
  _ControlledTaskRepository([List<FarmTask>? initialTasks])
    : _latest = initialTasks;

  final _updates = StreamController<List<FarmTask>>.broadcast();
  final watchedOwnerIds = <String>[];
  List<FarmTask>? _latest;

  void emit(List<FarmTask> tasks) {
    _latest = tasks;
    _updates.add(tasks);
  }

  void emitError() => _updates.addError(StateError('Permission denied'));

  Future<void> close() => _updates.close();

  @override
  Stream<List<FarmTask>> watchTasks(String ownerId) {
    watchedOwnerIds.add(ownerId);
    return Stream<List<FarmTask>>.multi((listener) {
      final subscription = _updates.stream.listen(
        listener.add,
        onError: listener.addError,
        onDone: listener.close,
      );
      listener.onCancel = subscription.cancel;
      if (_latest case final tasks?) listener.add(tasks);
    }).map((tasks) => tasks.where((task) => task.ownerId == ownerId).toList());
  }
}

FarmTask _task(
  String title,
  DateTime dueDate, {
  String ownerId = _ownerId,
  String status = FarmTask.pendingStatus,
}) {
  final dueAt = Timestamp.fromDate(dueDate);
  return FarmTask(
    id: title,
    ownerId: ownerId,
    title: title,
    description: '',
    type: 'general',
    dueAt: dueAt,
    priority: 'normal',
    status: status,
    createdAt: dueAt,
    updatedAt: dueAt,
  );
}

final _previousMonth = find.byTooltip('Prethodni mjesec');
final _nextMonth = find.byTooltip('Sljedeći mjesec');

MaterialLocalizations _calendarLocalizations(WidgetTester tester) =>
    MaterialLocalizations.of(tester.element(_previousMonth));

Finder _day(WidgetTester tester, DateTime date) {
  final localizations = _calendarLocalizations(tester);
  final label = RegExp.escape(
    '${localizations.formatDecimal(date.day)}, ${localizations.formatFullDate(date)}',
  );
  return find.bySemanticsLabel(RegExp('^$label(?:,|\$)'));
}

Finder _marker(WidgetTester tester, DateTime date) => find.descendant(
  of: _day(tester, date),
  matching: find.byWidgetPredicate(
    (widget) => switch (widget) {
      DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle)) => true,
      _ => false,
    },
    description: 'the calendar day marker',
  ),
);

bool? _isSelectedDay(WidgetTester tester, Finder day) {
  final semantics = find.descendant(
    of: day,
    matching: find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.selected != null,
    ),
    matchRoot: true,
  );
  return tester.widget<Semantics>(semantics).properties.selected;
}

Finder _selectedDate(DateTime date) =>
    find.text('Odabrani datum • ${formatShortDate(date)}');

Future<void> _tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openTaskList(
  WidgetTester tester,
  _ControlledTaskRepository repository,
) async {
  await pumpAuthApp(
    tester,
    FakeAuthService(currentUser: _user),
    AppRoutes.home,
    taskRepository: repository,
  );
  await _tapAndSettle(tester, find.text('Zadaci'));
}

Future<void> _openCalendar(WidgetTester tester) =>
    _tapAndSettle(tester, find.byTooltip('Kalendar aktivnosti'));

void main() {
  testWidgets(
    'Opens from tasks and navigates from December to January and back',
    (tester) async {
      final repository = _ControlledTaskRepository([]);
      addTearDown(repository.close);
      await _openTaskList(tester, repository);
      await _openCalendar(tester);
      expect(repository.watchedOwnerIds, [_user.uid, _user.uid, _user.uid]);

      final today = DateTime.now();
      final localizations = _calendarLocalizations(tester);
      expect(find.text(localizations.formatMonthYear(today)), findsOneWidget);
      final todayCell = find.bySemanticsLabel(RegExp(r', Danas$'));
      expect(_isSelectedDay(tester, todayCell), isTrue);
      expect(_selectedDate(today), findsOneWidget);

      for (var month = today.month; month > DateTime.january; month--) {
        await _tapAndSettle(tester, _previousMonth);
      }
      final january = find.text('siječanj ${today.year}.');
      expect(january, findsOneWidget);

      await _tapAndSettle(tester, _previousMonth);
      final december = find.text('prosinac ${today.year - 1}.');
      expect(december, findsOneWidget);
      await _tapAndSettle(tester, _nextMonth);
      expect(january, findsOneWidget);
      await _tapAndSettle(tester, _previousMonth);
      expect(december, findsOneWidget);
      expect(_selectedDate(today), findsOneWidget);

      final selected = DateTime(today.year - 1, DateTime.december, 15);
      await _tapAndSettle(tester, _day(tester, selected));
      expect(_selectedDate(selected), findsOneWidget);
      expect(_selectedDate(today), findsNothing);
      expect(_isSelectedDay(tester, _day(tester, selected)), isTrue);

      await _tapAndSettle(tester, december);
      final shifted = DateTime(selected.year - 1, selected.month, selected.day);
      await _tapAndSettle(
        tester,
        find.descendant(
          of: find.byType(YearPicker),
          matching: find.text(localizations.formatYear(shifted)),
        ),
      );
      expect(find.text('prosinac ${shifted.year}.'), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.text('siječanj ${shifted.year + 1}.'), findsOneWidget);
      expect(_selectedDate(shifted), findsOneWidget);

      await _tapAndSettle(tester, find.byTooltip('Natrag'));
      expect(find.text('Zadaci'), findsOneWidget);
    },
  );

  testWidgets(
    'Groups different times on one day and shows the next day separately',
    (tester) async {
      final now = DateTime.now();
      final day = DateTime.utc(now.year, now.month, 10);
      final nextDay = DateTime.utc(now.year, now.month, 11);
      final morning = _task('Zalij vrt', day.add(const Duration(minutes: 15)));
      final evening = _task(
        'Posij rotkvice',
        day.add(const Duration(hours: 23, minutes: 45)),
        status: FarmTask.completedStatus,
      );
      final nextMorning = _task(
        'Pograbi gredicu',
        nextDay.add(const Duration(minutes: 5)),
      );
      final repository = _ControlledTaskRepository([
        morning,
        evening,
        nextMorning,
      ]);
      addTearDown(repository.close);
      await _openTaskList(tester, repository);
      expect(find.text('${formatShortDate(day)} • Neizvršen'), findsOneWidget);
      expect(find.text('${formatShortDate(day)} • Izvršen'), findsOneWidget);
      await _openCalendar(tester);

      expect(_marker(tester, day), findsOneWidget);
      expect(_marker(tester, nextDay), findsOneWidget);
      await _tapAndSettle(tester, _day(tester, day));
      expect(find.text(morning.title), findsOneWidget);
      expect(find.text(evening.title), findsOneWidget);
      expect(find.text('Neizvršen'), findsOneWidget);
      expect(find.text('Izvršen'), findsOneWidget);
      expect(find.text(nextMorning.title), findsNothing);

      await _tapAndSettle(tester, _day(tester, nextDay));
      expect(find.text(nextMorning.title), findsOneWidget);
      expect(find.text(morning.title), findsNothing);
      expect(find.text(evening.title), findsNothing);
    },
  );

  testWidgets('Selecting a day with no activities shows the empty message', (
    tester,
  ) async {
    final now = DateTime.now();
    final busyDay = DateTime.utc(now.year, now.month, 10);
    final emptyDay = DateTime.utc(now.year, now.month, 11);
    final ownTask = _task('Zalij vrt', busyDay);
    final otherTask = _task('Poberi jabuke', emptyDay, ownerId: 'bob');
    final repository = _ControlledTaskRepository([ownTask, otherTask]);
    addTearDown(repository.close);
    await _openTaskList(tester, repository);
    await _openCalendar(tester);

    await _tapAndSettle(tester, _day(tester, busyDay));
    expect(find.text(ownTask.title), findsOneWidget);
    expect(find.text(_emptyCalendar), findsNothing);

    await _tapAndSettle(tester, _day(tester, emptyDay));
    expect(_selectedDate(emptyDay), findsOneWidget);
    expect(_marker(tester, emptyDay), findsNothing);
    expect(find.text(ownTask.title), findsNothing);
    expect(find.text(otherTask.title), findsNothing);
    expect(find.text(_emptyCalendar), findsOneWidget);
  });

  testWidgets(
    'An open calendar updates its list and markers on add, move, and delete',
    (tester) async {
      final now = DateTime.now();
      final originalDate = DateTime.utc(now.year, now.month, 10);
      final newDate = DateTime.utc(now.year, now.month, 11);
      final task = _task('Zalij vrt', originalDate);
      final repository = _ControlledTaskRepository([]);
      addTearDown(repository.close);
      await _openTaskList(tester, repository);
      await _openCalendar(tester);
      await _tapAndSettle(tester, _day(tester, originalDate));
      expect(find.text(_emptyCalendar), findsOneWidget);
      expect(_marker(tester, originalDate), findsNothing);
      expect(_marker(tester, newDate), findsNothing);

      repository.emit([task]);
      await tester.pumpAndSettle();
      expect(_selectedDate(originalDate), findsOneWidget);
      expect(_marker(tester, originalDate), findsOneWidget);
      expect(find.text(task.title), findsOneWidget);
      expect(find.text(_emptyCalendar), findsNothing);

      final moved = FarmTask.fromMap(task.id, {
        ...task.toMap(),
        'dueAt': Timestamp.fromDate(newDate),
      });
      repository.emit([moved]);
      await tester.pumpAndSettle();
      expect(_selectedDate(originalDate), findsOneWidget);
      expect(_isSelectedDay(tester, _day(tester, originalDate)), isTrue);
      expect(_marker(tester, originalDate), findsNothing);
      expect(_marker(tester, newDate), findsOneWidget);
      expect(find.text(task.title), findsNothing);
      expect(find.text(_emptyCalendar), findsOneWidget);

      await _tapAndSettle(tester, _day(tester, newDate));
      expect(find.text(task.title), findsOneWidget);
      expect(find.text('Neizvršen'), findsOneWidget);
      repository.emit([
        FarmTask.fromMap(task.id, {
          ...moved.toMap(),
          'status': FarmTask.completedStatus,
        }),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('Izvršen'), findsOneWidget);
      expect(_marker(tester, newDate), findsOneWidget);

      repository.emit([]);
      await tester.pumpAndSettle();
      expect(_selectedDate(newDate), findsOneWidget);
      expect(_marker(tester, newDate), findsNothing);
      expect(find.text(task.title), findsNothing);
      expect(find.text(_emptyCalendar), findsOneWidget);
      expect(repository.watchedOwnerIds, [_user.uid, _user.uid, _user.uid]);
    },
  );

  testWidgets('Shows loading, a fetch error, and retry', (tester) async {
    final repository = _ControlledTaskRepository();
    addTearDown(repository.close);
    await tester.pumpWidget(
      MaterialApp(
        home: ActivityCalendarScreen(
          repository: repository,
          ownerId: _user.uid,
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(_emptyCalendar), findsNothing);

    repository.emitError();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Učitavanje zadataka nije uspjelo.'), findsOneWidget);
    expect(find.text(_emptyCalendar), findsNothing);

    await tester.tap(find.text('Pokušaj ponovno'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(repository.watchedOwnerIds, [_user.uid, _user.uid]);

    repository.emit([]);
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Učitavanje zadataka nije uspjelo.'), findsNothing);
    expect(find.text(_emptyCalendar), findsOneWidget);
  });
}
