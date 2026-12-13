import 'package:agri_smart_guide/app/app.dart';
import 'package:agri_smart_guide/app/routes.dart';
import 'package:agri_smart_guide/features/auth/domain/auth_service.dart';
import 'package:agri_smart_guide/features/plots/domain/plot_model.dart';
import 'package:agri_smart_guide/features/weather/domain/weather_model.dart';
import 'package:agri_smart_guide/features/weather/domain/weather_repository.dart';
import 'package:agri_smart_guide/shared/models/farm_task.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/app_test_dependencies.dart';
import '../support/fake_auth_service.dart';

class _Forecast implements WeatherRepository {
  int calls = 0;
  @override
  Future<WeatherForecast> getForecast({
    required double latitude,
    required double longitude,
  }) async {
    calls++;
    return WeatherForecast(
      latitude: latitude,
      longitude: longitude,
      current: const CurrentWeather(
        temperature: 18,
        weatherCode: 2,
        windSpeed: 9,
        humidity: 63,
      ),
      daily: [
        DailyWeather(
          date: DateTime.now(),
          weatherCode: 2,
          maxTemperature: 22,
          minTemperature: 12,
          precipitationSum: 0,
        ),
      ],
    );
  }
}

void main() {
  testWidgets('Dashboard, tabs and plot actions on a phone', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const user = AuthUser(uid: 'alice', email: 'alice@example.com');
    final weather = _Forecast();
    final d = testAppDependencies(
      authService: FakeAuthService(currentUser: user),
      weatherRepository: weather,
    );
    final now = DateTime.now();
    final date = Timestamp.fromDate(DateTime.utc(now.year, now.month, now.day));
    await d.plotRepository.addPlot(
      Plot(
        id: '',
        ownerId: user.uid,
        name: 'Gornji vrt',
        areaHa: 2.4,
        soilType: 'Ilovača',
        locationName: 'Varaždin',
        coordinates: const GeoPoint(46.3, 16.3),
        createdAt: date,
        updatedAt: date,
      ),
    );
    for (final title in ['Pregledati nasad jabuka', 'Zaliti presadnice']) {
      await d.taskRepository.createTask(
        FarmTask(
          id: '',
          ownerId: user.uid,
          title: title,
          description: '',
          type: 'general',
          dueAt: date,
          priority: 'normal',
          status: FarmTask.pendingStatus,
          createdAt: date,
          updatedAt: date,
        ),
      );
    }
    await tester.pumpWidget(
      AgriSmartGuideApp(initialRoute: AppRoutes.home, dependencies: d),
    );
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    expect(find.text('Gornji vrt'), findsOneWidget);
    expect(find.text('0 od 2 dovršeno'), findsOneWidget);
    await tap('Zaliti presadnice');
    expect(find.text('1 od 2 dovršeno'), findsOneWidget);
    await tap('Prikaži sve');
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Danas'))
          .selected,
      isTrue,
    );
    await tap('Vrijeme');
    expect(weather.calls, 1);
    await tap('Više');
    expect(find.text('Uskoro'), findsNWidgets(5));
    await tap('Parcele');
    await tap('Gornji vrt');
    expect(find.text('Na ovoj parceli'), findsOneWidget);
    await tap('Zadaci');
    expect(find.text('Zaliti presadnice'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Na ovoj parceli'), findsOneWidget);
  });
}
