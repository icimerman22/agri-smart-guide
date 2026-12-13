import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_components.dart';
import 'package:flutter/material.dart';
import '../../auth/domain/auth_service.dart';
import '../../soil/domain/soil_repository.dart';
import '../domain/plot_repository.dart';
import '../domain/plot_model.dart';
import 'plot_detail_screen.dart';
import 'plot_form_screen.dart';

class PlotListScreen extends StatelessWidget {
  const PlotListScreen({
    super.key,
    this.plotActions,
    this.plotSnapshot,
    this.cropLabels = const {},
    required this.authService,
    required this.plotRepository,
    required this.soilRepository,
  });

  final Widget Function(Plot)? plotActions;
  final AsyncSnapshot<List<Plot>>? plotSnapshot;
  final Map<String, String> cropLabels;
  final AuthService authService;
  final PlotRepository plotRepository;
  final SoilRepository soilRepository;

  @override
  Widget build(BuildContext context) {
    final currentUser = authService.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Korisnik nije prijavljen.')),
      );
    }

    return Scaffold(
      appBar: const AppTopBar(title: 'Moje parcele'),
      body: plotSnapshot != null
          ? _list(context, plotSnapshot!)
          : StreamBuilder<List<Plot>>(
              stream: plotRepository.watchPlots(currentUser.uid),
              builder: _list,
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PlotFormScreen(
                authService: authService,
                plotRepository: plotRepository,
              ),
            ),
          );
        },
        tooltip: 'Dodaj parcelu',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _list(BuildContext context, AsyncSnapshot<List<Plot>> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const AppLoading();
    }

    if (snapshot.hasError) {
      return const AppMessage(
        'Učitavanje parcela nije uspjelo.',
        icon: Icons.cloud_off_outlined,
      );
    }

    final plots = snapshot.data ?? [];

    if (plots.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.eco_outlined,
              size: 52,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: AppSpace.lg),
            Text(
              'Nemate još dodanih parcela.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpace.lg),
            AppButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PlotFormScreen(
                      authService: authService,
                      plotRepository: plotRepository,
                    ),
                  ),
                );
              },
              icon: Icons.add,
              text: 'Dodaj prvu parcelu',
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(
        top: AppSpace.sm,
        bottom: AppSpace.listBottom,
      ),
      itemCount: plots.length,
      itemBuilder: (context, index) {
        final plot = plots[index];
        final crop = cropLabels[plot.activePlantingId];
        return AppCard(
          padding: EdgeInsets.zero,
          margin: AppSpace.tile,
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.grass)),
            title: Text(
              plot.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${plot.locationName} • ${plot.areaHa} ha'),
                if (crop != null) StatusLabel(crop),
              ],
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PlotDetailScreen(
                    plot: plot,
                    cropLabel: crop,
                    plotActions: plotActions,
                    authService: authService,
                    plotRepository: plotRepository,
                    soilRepository: soilRepository,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
