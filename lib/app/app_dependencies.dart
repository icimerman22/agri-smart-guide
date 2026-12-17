import '../features/auth/domain/auth_service.dart';
import '../features/crops/domain/crop_catalog_data_source.dart';
import '../features/notes/domain/note_repository.dart';
import '../features/plantings/domain/planting_repository.dart';
import '../features/plots/domain/plot_repository.dart';
import '../features/profile/domain/profile_repository.dart';
import '../features/soil/domain/soil_repository.dart';
import '../features/tasks/domain/task_repository.dart';
import '../features/weather/domain/weather_repository.dart';
import '../features/harvest/domain/harvest_repository.dart';

class AppDependencies {
  const AppDependencies({
    required this.authService,
    required this.profileRepository,
    required this.taskRepository,
    required this.noteRepository,
    required this.plotRepository,
    required this.soilRepository,
    required this.plantingRepository,
    required this.cropDataSource,
    required this.weatherRepository,
    required this.harvestRepository,
  });

  final AuthService authService;
  final ProfileRepository profileRepository;
  final TaskRepository taskRepository;
  final NoteRepository noteRepository;
  final PlotRepository plotRepository;
  final SoilRepository soilRepository;
  final PlantingRepository plantingRepository;
  final CropCatalogDataSource cropDataSource;
  final WeatherRepository weatherRepository;
  final HarvestRepository harvestRepository;
}
