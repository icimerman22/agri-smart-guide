import 'package:agri_smart_guide/app/app_dependencies.dart';
import 'package:agri_smart_guide/features/auth/domain/auth_service.dart';
import 'package:agri_smart_guide/features/harvest/data/firestore_harvest_repository.dart';
import 'package:agri_smart_guide/features/harvest/domain/harvest_repository.dart';
import 'package:agri_smart_guide/features/notes/data/firestore_note_repository.dart';
import 'package:agri_smart_guide/features/notes/domain/note_repository.dart';
import 'package:agri_smart_guide/features/plantings/data/firestore_planting_repository.dart';
import 'package:agri_smart_guide/features/plots/data/firestore_plot_repository.dart';
import 'package:agri_smart_guide/features/profile/domain/profile_repository.dart';
import 'package:agri_smart_guide/features/soil/data/firestore_soil_repository.dart';
import 'package:agri_smart_guide/features/tasks/domain/task_repository.dart';
import 'package:agri_smart_guide/features/weather/data/open_meteo_weather_repository.dart';
import 'package:agri_smart_guide/features/weather/domain/weather_repository.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fake_crop_catalog_data_source.dart';
import 'fake_profile_repository.dart';
import 'fake_task_repository.dart';

AppDependencies testAppDependencies({
  required AuthService authService,
  WeatherRepository? weatherRepository,
  ProfileRepository? profileRepository,
  TaskRepository? taskRepository,
  NoteRepository? noteRepository,
  HarvestRepository? harvestRepository,
}) {
  final firestore = FakeFirebaseFirestore();
  return AppDependencies(
    authService: authService,
    profileRepository: profileRepository ?? FakeProfileRepository(),
    taskRepository: taskRepository ?? FakeTaskRepository(),
    noteRepository:
    noteRepository ?? FirestoreNoteRepository(firestore: firestore),
    plotRepository: FirestorePlotRepository(firestore: firestore),
    soilRepository: FirestoreSoilRepository(firestore: firestore),
    plantingRepository: FirestorePlantingRepository(firestore: firestore),
    harvestRepository:
    harvestRepository ?? FirestoreHarvestRepository(firestore: firestore),
    cropDataSource: FakeCropCatalogDataSource(),
    weatherRepository:
    weatherRepository ??
        OpenMeteoWeatherRepository(
          client: MockClient((_) async => http.Response('', 503)),
        ),
  );
}
