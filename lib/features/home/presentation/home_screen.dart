import 'package:flutter/material.dart';
import '../../../app/app_dependencies.dart';
import '../../../app/routes.dart';
import '../../../shared/widgets/app_button.dart';
import '../../auth/domain/auth_service.dart';
import '../../auth/presentation/auth_keys.dart';
import '../../profile/presentation/profile_keys.dart';
import '../../crops/presentation/crop_catalog_screen.dart';
import '../../notes/presentation/note_keys.dart';
import '../../notes/presentation/note_list_screen.dart';
import '../../plantings/presentation/planting_keys.dart';
import '../../plantings/presentation/planting_list_screen.dart';
import '../../plots/presentation/plot_list_screen.dart';
import '../../tasks/presentation/task_list_screen.dart';
import '../../weather/presentation/weather_screen.dart';
import '../../soil/presentation/soil_records_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.dependencies});

  final AppDependencies dependencies;

  AuthService get authService => dependencies.authService;

  static const logoutErrorMessage = 'Odjava nije uspjela. Pokušajte ponovno.';

  /// Signs out. On failure shows a user-friendly message instead of the raw
  /// exception and replaces any previous message, so repeated attempts do
  /// not queue SnackBars.
  Future<void> _handleLogout(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await authService.signOut();
    } catch (_) {
      if (!context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(logoutErrorMessage)));
    }
  }

  void _openCropCatalog(BuildContext context) {
    Navigator.of(
      context,
    ).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            CropCatalogScreen(dataSource: dependencies.cropDataSource),
      ),
    );
  }

  void _openPlotList(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlotListScreen(
          authService: authService,
          plotRepository: dependencies.plotRepository,
          soilRepository: dependencies.soilRepository,
        ),
      ),
    );
  }

  void _openPlantingList(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlantingListScreen(
          authService: authService,
          plotRepository: dependencies.plotRepository,
          plantingRepository: dependencies.plantingRepository,
          cropDataSource: dependencies.cropDataSource,
        ),
      ),
    );
  }

  void _openTaskList(BuildContext context, String ownerId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TaskListScreen(
          authService: authService,
          ownerId: ownerId,
          repository: dependencies.taskRepository,
        ),
      ),
    );
  }

  void _openNoteList(BuildContext context, String ownerId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NoteListScreen(
          authService: authService,
          ownerId: ownerId,
          noteRepository: dependencies.noteRepository,
          plotRepository: dependencies.plotRepository,
          cropDataSource: dependencies.cropDataSource,
        ),
      ),
    );
  }

  void _openWeather(BuildContext context) {
    final userId = authService.currentUser?.uid;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WeatherScreen(
          weatherRepository: dependencies.weatherRepository,
          plotsStream: userId != null
              ? dependencies.plotRepository.watchPlots(userId)
              : null,
        ),
      ),
    );
  }

  void _openSoilRecords(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SoilRecordsScreen(
          authService: authService,
          plotRepository: dependencies.plotRepository,
          soilRepository: dependencies.soilRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = authService.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agri Smart Guide'),
        actions: [
          IconButton(
            key: ProfileKeys.openProfile,
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profil',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.profile),
          ),
          IconButton(
            key: AuthKeys.logoutIcon,
            icon: const Icon(Icons.logout),
            tooltip: 'Odjava',
            onPressed: () => _handleLogout(context),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          // Extra bottom space lets the last buttons scroll above a SnackBar,
          // so the user can retry logout while the error message is shown.
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Dobrodošli u Agri Smart Guide!',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Demonstracijski početni zaslon',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Text(
                'Prijavljeni ste kao:\n${user?.email ?? 'Nepoznati korisnik'}',
                style: const TextStyle(fontSize: 14, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              AppButton(
                text: 'Katalog kultura',
                onPressed: () => _openCropCatalog(context),
              ),
              const SizedBox(height: 12),
              AppButton(
                text: 'Moje parcele',
                onPressed: () => _openPlotList(context),
              ),
              const SizedBox(height: 12),

              AppButton(
                text: 'Podaci o tlu',
                onPressed: user == null
                    ? null
                    : () => _openSoilRecords(context),
              ),
              const SizedBox(height: 12),
              AppButton(
                key: PlantingKeys.openPlantingList,
                text: 'Moje sadnje',
                onPressed: () => _openPlantingList(context),
              ),

              const SizedBox(height: 12),
              AppButton(
                text: 'Vremenska prognoza',
                onPressed: () => _openWeather(context),
              ),
              const SizedBox(height: 12),
              AppButton(
                text: 'Zadaci',
                onPressed: user == null
                    ? null
                    : () => _openTaskList(context, user.uid),
              ),

              const SizedBox(height: 12),

              AppButton(
                key: NoteKeys.openNoteList,
                text: 'Bilješke',
                onPressed: user == null
                    ? null
                    : () => _openNoteList(context, user.uid),
              ),

              const SizedBox(height: 12),
              AppButton(
                key: AuthKeys.logout,
                text: 'Odjavi se',
                variant: AppButtonVariant.secondary,
                onPressed: () => _handleLogout(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
