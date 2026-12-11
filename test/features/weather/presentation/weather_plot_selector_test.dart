import 'dart:async';
import 'dart:convert';

import 'package:agri_smart_guide/features/plots/domain/plot_model.dart';
import 'package:agri_smart_guide/features/weather/data/open_meteo_weather_repository.dart';
import 'package:agri_smart_guide/features/weather/presentation/weather_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Plot _plot(String id, String name, double latitude) => Plot(
  id: id,
  ownerId: 'user-1',
  name: name,
  areaHa: 1,
  soilType: 'ilovača',
  locationName: '',
  coordinates: GeoPoint(latitude, 16),
  createdAt: Timestamp.fromMillisecondsSinceEpoch(0),
  updatedAt: Timestamp.fromMillisecondsSinceEpoch(0),
);

void main() {
  testWidgets('odabir parcele učitava njezinu prognozu, a brisanje parcele '
      'vraća izbor na prvu', (tester) async {
    final requestedLatitudes = <String>[];
    final client = MockClient((request) async {
      requestedLatitudes.add(request.url.queryParameters['latitude']!);
      return http.Response(
        jsonEncode({
          'latitude': 45.0,
          'longitude': 16.0,
          'current': {
            'temperature_2m': 10.0,
            'weather_code': 0,
            'wind_speed_10m': 5.0,
          },
          'daily': {
            'time': ['2026-12-11'],
            'weather_code': [0],
            'temperature_2m_max': [12.0],
            'temperature_2m_min': [3.0],
          },
        }),
        200,
      );
    });
    final plots = StreamController<List<Plot>>();
    addTearDown(plots.close);
    final first = _plot('a', 'Voćnjak', 45.1);
    final second = _plot('b', 'Vrt', 46.2);

    await tester.pumpWidget(
      MaterialApp(
        home: WeatherScreen(
          weatherRepository: OpenMeteoWeatherRepository(client: client),
          plotsStream: plots.stream,
        ),
      ),
    );
    plots.add([first, second]);
    await tester.pumpAndSettle();
    expect(requestedLatitudes.last, startsWith('45.1'));

    await tester.tap(find.byType(DropdownButtonFormField<Plot>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vrt').last);
    await tester.pumpAndSettle();

    expect(requestedLatitudes.last, startsWith('46.2'));
    expect(
      find.descendant(
        of: find.byType(DropdownButtonFormField<Plot>),
        matching: find.text('Vrt'),
      ),
      findsOneWidget,
    );

    // The selected plot disappears from the list (e.g. it was deleted).
    plots.add([first]);
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(DropdownButtonFormField<Plot>),
        matching: find.text('Voćnjak'),
      ),
      findsOneWidget,
    );
  });
}
