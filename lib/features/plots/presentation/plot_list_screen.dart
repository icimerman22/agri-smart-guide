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
    required this.authService,
    required this.plotRepository,
    required this.soilRepository,
  });

  final Widget Function(Plot)? plotActions;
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
      appBar: AppBar(title: const Text('Moje parcele')),
      body: StreamBuilder<List<Plot>>(
        stream: plotRepository.watchPlots(currentUser.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppLoading();
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Došlo je do pogreške: ${snapshot.error}'),
            );
          }

          final plots = snapshot.data ?? [];

          if (plots.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.eco_outlined, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text(
                    'Nemate još dodanih parcela.',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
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
                    icon: const Icon(Icons.add),
                    label: const Text('Dodaj prvu parcelu'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: plots.length,
            itemBuilder: (context, index) {
              final plot = plots[index];
              return AppCard(
                padding: EdgeInsets.zero,
                margin: AppSpace.tile,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.green,
                    child: Icon(Icons.grass, color: Colors.white),
                  ),
                  title: Text(
                    plot.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('${plot.locationName} • ${plot.areaHa} ha'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PlotDetailScreen(
                          plot: plot,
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
        },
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
}
