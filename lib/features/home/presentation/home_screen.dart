import '../../../shared/models/planting.dart';
import '../../../shared/models/user_profile.dart';
import '../../profile/domain/farm_location.dart';
import '../../../shared/models/crop.dart';
import '../../plantings/domain/planting_stage.dart';
import 'package:flutter/material.dart';
import '../../../app/app_dependencies.dart';
import '../../../app/routes.dart';
import '../../../shared/widgets/app_components.dart';
import '../../notes/presentation/note_form_screen.dart';
import '../../notes/presentation/note_link_options.dart';
import '../../plots/presentation/plot_form_screen.dart';
import '../../plots/domain/plot_model.dart';
import '../../tasks/presentation/task_form_screen.dart';
import '../../weather/domain/weather_model.dart';
import 'dashboard.dart';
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
import '../../harvest/presentation/harvest_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.dependencies});
  final AppDependencies dependencies;
  static const logoutErrorMessage = 'Odjava nije uspjela. Pokušajte ponovno.';
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppDependencies get d => widget.dependencies;
  AuthService get authService => d.authService;
  late final uid = authService.currentUser!.uid;
  int index = 0;
  int todayRequest = 0;
  final visited = {0};
  late final plots = d.plotRepository.watchPlots(uid);
  String? selectedId;
  (double, double)? coordinates;
  Future<WeatherForecast>? forecast;
  void select(int value) => setState(() {
    index = value;
    visited.add(value);
  });
  void open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  late Future<UserProfile> account = d.profileRepository.loadProfile(uid);
  Future<void> accountPage(String route) async {
    await Navigator.pushNamed(context, route);
    if (mounted && authService.currentUser?.uid == uid) {
      setState(() => account = d.profileRepository.loadProfile(uid));
    }
  }

  void profile() => accountPage(AppRoutes.profile);
  Future<void> newNote() async {
    final options = NoteLinkOptions(
      ownerId: uid,
      plotRepository: d.plotRepository,
      cropDataSource: d.cropDataSource,
    );
    try {
      final route = MaterialPageRoute<void>(
        builder: (_) => NoteFormScreen(
          ownerId: uid,
          noteRepository: d.noteRepository,
          linkOptions: options,
        ),
      );
      await Navigator.of(context).push(route);
      await route.completed;
    } finally {
      options.dispose();
    }
  }

  void newTask() => open(
    TaskFormScreen(
      ownerId: uid,
      onSave: (task) async {
        if (authService.currentUser?.uid != uid) {
          throw const AuthException('no-current-user');
        }
        await d.taskRepository.createTask(task);
      },
    ),
  );
  Widget tasks([String? id]) => TaskListScreen(
    authService: authService,
    ownerId: uid,
    repository: d.taskRepository,
    parcelId: id,
    todayRequest: todayRequest,
  );
  Widget notes([String? id]) => NoteListScreen(
    authService: authService,
    ownerId: uid,
    noteRepository: d.noteRepository,
    plotRepository: d.plotRepository,
    cropDataSource: d.cropDataSource,
    parcelId: id,
  );
  Widget plantings([String? id]) => PlantingListScreen(
    authService: authService,
    plotRepository: d.plotRepository,
    plantingRepository: d.plantingRepository,
    cropDataSource: d.cropDataSource,
    parcelId: id,
  );
  Widget soil([String? id]) => SoilRecordsScreen(
    authService: authService,
    plotRepository: d.plotRepository,
    soilRepository: d.soilRepository,
    parcelId: id,
  );
  Widget harvests([String? id]) => HarvestListScreen(
    authService: authService,
    plotRepository: d.plotRepository,
    plantingRepository: d.plantingRepository,
    harvestRepository: d.harvestRepository,
    cropDataSource: d.cropDataSource,
    parcelId: id,
  );

  Widget plotActions(Plot plot) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SectionHeading('Na ovoj parceli'),
      AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            AppMenuTile(
              Icons.grass,
              'Sadnje',
              onTap: () => open(plantings(plot.id)),
            ),
            AppMenuTile(
              Icons.science_outlined,
              'Analiza tla',
              onTap: () => open(soil(plot.id)),
            ),
            AppMenuTile(
              Icons.checklist,
              'Zadaci',
              onTap: () => open(tasks(plot.id)),
            ),
            AppMenuTile(
              Icons.edit_note,
              'Bilješke',
              onTap: () => open(notes(plot.id)),
            ),
          ],
        ),
      ),
    ],
  );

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
        ..showSnackBar(
          const SnackBar(content: Text(HomeScreen.logoutErrorMessage)),
        );
    }
  }

  Widget more() => Scaffold(
    appBar: const AppTopBar(title: 'Više'),
    body: ListView(
      padding: AppSpace.list,
      children: [
        const SectionHeading('Poljoprivreda'),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              AppMenuTile(
                Icons.local_florist_outlined,
                'Katalog kultura',
                onTap: () =>
                    open(CropCatalogScreen(dataSource: d.cropDataSource)),
              ),
              AppMenuTile(
                Icons.grass,
                'Moje sadnje',
                key: PlantingKeys.openPlantingList,
                onTap: () => open(plantings()),
              ),
              AppMenuTile(
                Icons.science_outlined,
                'Analiza tla',
                onTap: () => open(soil()),
              ),
              AppMenuTile(
                Icons.edit_note,
                'Bilješke',
                key: NoteKeys.openNoteList,
                onTap: () => open(notes()),
              ),
              AppMenuTile(
                Icons.agriculture_outlined,
                'Berba i prinos',
                onTap: () => open(harvests()),
              ),
            ],
          ),
        ),
        const SectionHeading('Račun'),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              AppMenuTile(
                Icons.person_outline,
                'Profil',
                subtitle: authService.currentUser?.email,
                onTap: profile,
              ),
              AppMenuTile(
                Icons.settings_outlined,
                'Postavke',
                onTap: () => accountPage(AppRoutes.settings),
              ),
              AppMenuTile(
                Icons.logout,
                'Odjavi se',
                key: AuthKeys.logout,
                onTap: () => _handleLogout(context),
              ),
            ],
          ),
        ),
        const SectionHeading('U pripremi'),
        const AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              AppMenuTile(
                Icons.satellite_alt_outlined,
                'Stanje vegetacije (NDVI)',
              ),
              AppMenuTile(Icons.loop, 'Plodored'),
              AppMenuTile(Icons.bar_chart, 'Statistika'),
              AppMenuTile(Icons.notifications_outlined, 'Obavijesti'),
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (authService.currentUser == null) return const SizedBox.shrink();
    return FutureBuilder<UserProfile>(
      future: account,
      builder: (context, user) => _tabs(user),
    );
  }

  Widget _tabs(AsyncSnapshot<UserProfile> user) {
    final name = user.data?.firstName.trim() ?? '';
    final last = user.data?.lastName.trim() ?? '';
    final locationSetting = FarmLocation.fromMap(
      user.data?.primaryLocation ?? {},
    );
    return StreamBuilder<List<Plot>>(
      stream: plots,
      builder: (context, snapshot) {
        final available = snapshot.data ?? const <Plot>[];
        final current =
            available.where((p) => p.id == selectedId).firstOrNull ??
            available.firstOrNull;
        final location = (
          current?.coordinates.latitude ?? locationSetting?.latitude ?? 45.815,
          current?.coordinates.longitude ??
              locationSetting?.longitude ??
              15.981,
        );
        if (snapshot.connectionState != ConnectionState.waiting &&
            (current != null || user.connectionState == ConnectionState.done) &&
            coordinates != location) {
          coordinates = location;
          forecast = d.weatherRepository.getForecast(
            latitude: location.$1,
            longitude: location.$2,
          );
        }
        void refresh() => setState(() {
          coordinates = null;
        });
        Widget tab(int i) => switch (i) {
          0 => Scaffold(
            appBar: AppTopBar(
              leading: Icon(
                Icons.eco_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: 'Agri Smart Guide',
              actions: [
                IconButton(
                  key: ProfileKeys.openProfile,
                  tooltip: 'Profil',
                  icon: name.isEmpty
                      ? const Icon(Icons.account_circle_outlined)
                      : CircleAvatar(
                          radius: 16,
                          child: Text(
                            (name.characters.first +
                                    (last.isEmpty ? '' : last.characters.first))
                                .toUpperCase(),
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ),
                  onPressed: profile,
                ),
                IconButton(
                  key: AuthKeys.logoutIcon,
                  tooltip: 'Odjava',
                  icon: const Icon(Icons.logout),
                  onPressed: () => _handleLogout(context),
                ),
              ],
            ),
            body: Dashboard(
              name: name,
              dependencies: d,
              uid: uid,
              forecast: forecast,
              location:
                  current?.name ??
                  locationSetting?.name ??
                  'Zagreb · zadana lokacija',
              onWeather: () => select(3),
              onRefresh: refresh,
              onToday: () {
                todayRequest++;
                select(2);
              },
              onTask: newTask,
              onNote: newNote,
              onPlantings: () => open(plantings()),
              onHarvests: () => open(harvests()),
              onTasks: () => select(2),
              onPlot: () => open(
                PlotFormScreen(
                  authService: authService,
                  plotRepository: d.plotRepository,
                ),
              ),
            ),
          ),
          1 => _PlotsTab(
            dependencies: d,
            uid: uid,
            snapshot: snapshot,
            actions: plotActions,
          ),
          2 => tasks(),
          3 =>
            forecast == null
                ? const AppLoading()
                : WeatherScreen(
                    weatherRepository: d.weatherRepository,
                    initialPlot: current,
                    availablePlots: available,
                    sharedForecast: forecast,
                    fallbackLocation: locationSetting?.name,
                    onRefresh: refresh,
                    onSelect: (p) => setState(() => selectedId = p.id),
                  ),
          _ => more(),
        };
        return PopScope(
          canPop: index == 0,
          onPopInvokedWithResult: (popped, result) {
            if (!popped) select(0);
          },
          child: Scaffold(
            body: IndexedStack(
              index: index,
              children: [
                for (var i = 0; i < 5; i++)
                  TickerMode(
                    enabled: i == index,
                    child: HeroMode(
                      enabled: i == index,
                      child: visited.contains(i)
                          ? tab(i)
                          : const SizedBox.shrink(),
                    ),
                  ),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: index,
              onDestinationSelected: select,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Početna',
                ),
                NavigationDestination(
                  icon: Icon(Icons.map_outlined),
                  selectedIcon: Icon(Icons.map),
                  label: 'Parcele',
                ),
                NavigationDestination(
                  icon: Icon(Icons.checklist_rounded),
                  label: 'Zadaci',
                ),
                NavigationDestination(
                  icon: Icon(Icons.wb_sunny_outlined),
                  selectedIcon: Icon(Icons.wb_sunny),
                  label: 'Vrijeme',
                ),
                NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  selectedIcon: Icon(Icons.grid_view),
                  label: 'Više',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PlotsTab extends StatefulWidget {
  const _PlotsTab({
    required this.dependencies,
    required this.uid,
    required this.snapshot,
    required this.actions,
  });
  final AppDependencies dependencies;
  final String uid;
  final AsyncSnapshot<List<Plot>> snapshot;
  final Widget Function(Plot) actions;
  @override
  State<_PlotsTab> createState() => _PlotsTabState();
}

class _PlotsTabState extends State<_PlotsTab> {
  late final plantings = widget.dependencies.plantingRepository.watchPlantings(
    widget.uid,
  );
  late final catalog = widget.dependencies.cropDataSource.loadCrops();
  @override
  Widget build(BuildContext context) {
    final d = widget.dependencies;
    return FutureBuilder<List<Crop>>(
      future: catalog,
      builder: (context, crops) {
        final names = {
          for (final crop in crops.data ?? const <Crop>[]) crop.id: crop.name,
        };
        return StreamBuilder(
          stream: plantings,
          builder: (context, state) {
            final labels = <String, String>{};
            for (final planting in state.data ?? const <Planting>[]) {
              final name = names[planting.cropId];
              if (name != null) {
                labels[planting.id] =
                    '$name · ${PlantingStage.labelOf(planting.stage)}';
              }
            }
            return PlotListScreen(
              authService: d.authService,
              plotRepository: d.plotRepository,
              soilRepository: d.soilRepository,
              plotActions: widget.actions,
              plotSnapshot: widget.snapshot,
              cropLabels: labels,
            );
          },
        );
      },
    );
  }
}
