import 'package:agri_smart_guide/app/app_dependencies.dart';
import 'package:agri_smart_guide/app/theme/app_theme.dart';
import 'package:agri_smart_guide/features/auth/domain/auth_service.dart';
import 'package:agri_smart_guide/features/home/domain/dashboard_overview.dart';
import 'package:agri_smart_guide/features/home/presentation/dashboard.dart';
import 'package:agri_smart_guide/features/home/presentation/dashboard_cards.dart';
import 'package:agri_smart_guide/features/notes/data/firestore_note_repository.dart';
import 'package:agri_smart_guide/features/plots/data/firestore_plot_repository.dart';
import 'package:agri_smart_guide/features/soil/data/firestore_soil_repository.dart';
import 'package:agri_smart_guide/features/weather/data/open_meteo_weather_repository.dart';
import 'package:agri_smart_guide/features/weather/domain/weather_model.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../support/fake_auth_service.dart';
import '../../../support/fake_crop_catalog_data_source.dart';
import '../../../support/fake_profile_repository.dart';
import '../../../support/fake_task_repository.dart';
import '../dashboard_test_helpers.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: ListView(children: [child])),
);

WeatherForecast _forecast(DateTime today, int days) => WeatherForecast(
  latitude: 46.3,
  longitude: 16.3,
  current: const CurrentWeather(temperature: 4, weatherCode: 0),
  daily: [
    for (var i = 0; i < days; i++)
      DailyWeather(
        date: DateTime(today.year, today.month, today.day + i),
        weatherCode: 0,
        maxTemperature: 6.0 + i,
        minTemperature: -2.0 + i,
      ),
  ],
);

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(600, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('ActiveCropsCard', () {
    testWidgets('lists active crops and opens "Moje sadnje" on tap', (
      tester,
    ) async {
      var opened = 0;
      await tester.pumpWidget(
        _app(
          ActiveCropsCard(
            ownerId: 'alice',
            plantingRepository: FakePlantings([
              planting('a', stage: 'flowering'),
              planting('b', cropId: 'x', status: 'completed'),
            ]),
            cropDataSource: FakeCropCatalogDataSource(),
            onOpen: () => opened++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rajčica'), findsOneWidget);
      expect(find.text('Cvatnja'), findsOneWidget);
      await tester.tap(find.text('Rajčica'));
      await tester.tap(find.text('Moje sadnje'));
      expect(opened, 2);
    });

    testWidgets('shows a message when nothing is growing', (tester) async {
      await tester.pumpWidget(
        _app(
          ActiveCropsCard(
            ownerId: 'alice',
            plantingRepository: FakePlantings(),
            cropDataSource: FakeCropCatalogDataSource(),
            onOpen: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Trenutačno nema kultura u uzgoju.'), findsOneWidget);
    });

    testWidgets('shows an error with retry that reloads the data', (
      tester,
    ) async {
      final repo = FakePlantings([planting('a')], true);
      await tester.pumpWidget(
        _app(
          ActiveCropsCard(
            ownerId: 'alice',
            plantingRepository: repo,
            cropDataSource: FakeCropCatalogDataSource(),
            onOpen: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kulture nisu dostupne.'), findsOneWidget);
      repo.fail = false;
      await tester.tap(find.text('Pokušaj ponovno'));
      await tester.pumpAndSettle();
      expect(find.text('Rajčica'), findsOneWidget);
    });
  });

  group('RecentActivityCard', () {
    testWidgets('shows the newest five activities and opens their screen', (
      tester,
    ) async {
      final tasks = FakeTaskRepository();
      await tasks.createTask(
        task(
          '',
          due: DateTime(2026, 12, 19),
          title: 'Orezati voćke',
          completed: true,
          completedAt: DateTime(2026, 12, 19, 9),
        ),
      );
      final opened = <ActivityType>[];
      await tester.pumpWidget(
        _app(
          RecentActivityCard(
            ownerId: 'alice',
            tasks: tasks.watchTasks('alice'),
            plantingRepository: FakePlantings([
              planting('p', plantedAt: DateTime(2026, 9, 1)),
            ]),
            harvestRepository: FakeHarvests([
              for (var d = 1; d <= 5; d++)
                harvest('h$d', plantingId: 'p', at: DateTime(2026, 12, d)),
            ]),
            cropDataSource: FakeCropCatalogDataSource(),
            onOpen: opened.add,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsNWidgets(5));
      expect(find.text('Dovršen zadatak · Orezati voćke'), findsOneWidget);
      expect(find.text('Berba · Rajčica'), findsNWidgets(4));
      expect(find.text('Sadnja · Rajčica'), findsNothing);
      await tester.tap(find.text('Dovršen zadatak · Orezati voćke'));
      await tester.tap(find.text('Berba · Rajčica').first);
      expect(opened, [ActivityType.taskCompleted, ActivityType.harvest]);
    });

    testWidgets('shows a message when there is no activity', (tester) async {
      await tester.pumpWidget(
        _app(
          RecentActivityCard(
            ownerId: 'alice',
            tasks: FakeTaskRepository().watchTasks('alice'),
            plantingRepository: FakePlantings(),
            harvestRepository: FakeHarvests(),
            cropDataSource: FakeCropCatalogDataSource(),
            onOpen: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Još nema zabilježenih aktivnosti.'), findsOneWidget);
    });

    testWidgets('shows an error when one source fails', (tester) async {
      await tester.pumpWidget(
        _app(
          RecentActivityCard(
            ownerId: 'alice',
            tasks: FakeTaskRepository().watchTasks('alice'),
            plantingRepository: FakePlantings(),
            harvestRepository: FakeHarvests(const [], true),
            cropDataSource: FakeCropCatalogDataSource(),
            onOpen: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Aktivnosti nisu dostupne.'), findsOneWidget);
    });
  });

  group('ForecastDaysRow', () {
    testWidgets('shows three days after today', (tester) async {
      final now = DateTime(2026, 12, 20);
      await tester.pumpWidget(
        _app(ForecastDaysRow(forecast: _forecast(now, 7), now: now)),
      );
      expect(find.text('Pon'), findsOneWidget);
      expect(find.text('Uto'), findsOneWidget);
      expect(find.text('Sri'), findsOneWidget);
      expect(find.text('Ned'), findsNothing);
      expect(find.text('7° / -1°'), findsOneWidget);
    });

    testWidgets('shows a message without future days', (tester) async {
      final now = DateTime(2026, 12, 20);
      await tester.pumpWidget(
        _app(ForecastDaysRow(forecast: _forecast(now, 1), now: now)),
      );
      expect(
        find.text('Prognoza za sljedeće dane nije dostupna.'),
        findsOneWidget,
      );
    });
  });

  group('Dashboard', () {
    const user = AuthUser(uid: 'alice', email: 'alice@example.com');

    Future<Map<String, int>> pumpDashboard(
      WidgetTester tester, {
      required FakeTaskRepository tasks,
      required FakePlantings plantings,
      FakeHarvests? harvests,
    }) async {
      _tallScreen(tester);
      final firestore = FakeFirebaseFirestore();
      final calls = <String, int>{};
      void count(String name) => calls[name] = (calls[name] ?? 0) + 1;
      final d = AppDependencies(
        authService: FakeAuthService(currentUser: user),
        profileRepository: FakeProfileRepository(),
        taskRepository: tasks,
        noteRepository: FirestoreNoteRepository(firestore: firestore),
        plotRepository: FirestorePlotRepository(firestore: firestore),
        soilRepository: FirestoreSoilRepository(firestore: firestore),
        plantingRepository: plantings,
        harvestRepository: harvests ?? FakeHarvests(),
        cropDataSource: FakeCropCatalogDataSource(),
        weatherRepository: OpenMeteoWeatherRepository(
          client: MockClient((_) async => http.Response('', 503)),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Dashboard(
              dependencies: d,
              uid: user.uid,
              name: 'Ana',
              forecast: Future.value(_forecast(DateTime.now(), 4)),
              location: 'Varaždin',
              onWeather: () => count('weather'),
              onRefresh: () {},
              onToday: () => count('tasks'),
              onPlot: () {},
              onTask: () {},
              onNote: () {},
              onPlantings: () => count('plantings'),
              onHarvests: () => count('harvests'),
              onTasks: () => count('taskTab'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return calls;
    }

    testWidgets('shows all four cards and opens their screens', (tester) async {
      final now = DateTime.now();
      final tasks = FakeTaskRepository();
      await tasks.createTask(task('', due: now, title: 'Zaliti presadnice'));
      await tasks.createTask(
        task(
          '',
          due: now.add(const Duration(days: 3)),
          title: 'Prskati voćnjak',
        ),
      );
      await tasks.createTask(
        task('', due: now.add(const Duration(days: 9)), title: 'Kasnije'),
      );
      final calls = await pumpDashboard(
        tester,
        tasks: tasks,
        plantings: FakePlantings([planting('p')]),
      );

      expect(find.text('Zadaci za 7 dana'), findsOneWidget);
      expect(find.text('Zaliti presadnice'), findsOneWidget);
      expect(find.text('Prskati voćnjak'), findsOneWidget);
      expect(find.text('Kasnije'), findsNothing);
      expect(find.text('Danas'), findsOneWidget);
      expect(find.byKey(DashboardKeys.forecastDays), findsOneWidget);
      expect(find.text('Rajčica'), findsOneWidget);
      expect(find.text('Sadnja · Rajčica'), findsOneWidget);

      await tester.tap(find.text('Varaždin'));
      await tester.tap(find.text('Prikaži sve'));
      await tester.tap(find.text('Rajčica'));
      await tester.tap(find.text('Sadnja · Rajčica'));
      expect(calls, {'weather': 1, 'tasks': 1, 'plantings': 2});
    });

    testWidgets('a failing card does not hide the other cards', (tester) async {
      final tasks = FakeTaskRepository();
      await tasks.createTask(
        task('', due: DateTime.now(), title: 'Zaliti presadnice'),
      );
      await pumpDashboard(
        tester,
        tasks: tasks,
        plantings: FakePlantings(const [], true),
      );
      expect(find.text('Kulture nisu dostupne.'), findsOneWidget);
      expect(find.text('Aktivnosti nisu dostupne.'), findsOneWidget);
      expect(find.text('Zaliti presadnice'), findsOneWidget);
      expect(find.text('4 °C'), findsOneWidget);
      expect(find.byKey(DashboardKeys.forecastDays), findsOneWidget);
    });

    testWidgets('empty cards show messages instead of blank space', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        tasks: FakeTaskRepository(),
        plantings: FakePlantings(),
      );
      expect(find.text('Nema zadataka u sljedećih 7 dana.'), findsOneWidget);
      expect(find.text('Trenutačno nema kultura u uzgoju.'), findsOneWidget);
      expect(find.text('Još nema zabilježenih aktivnosti.'), findsOneWidget);
    });
  });
}
