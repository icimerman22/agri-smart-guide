import '../../../shared/widgets/app_components.dart';
import 'package:flutter/material.dart';
import '../../auth/domain/auth_service.dart';
import '../../soil/domain/soil_repository.dart';
import '../../soil/domain/soil_record.dart';
import '../../soil/presentation/soil_recommendations_section.dart';
import '../domain/plot_repository.dart';
import '../domain/plot_model.dart';
import 'plot_form_screen.dart';

class PlotDetailScreen extends StatefulWidget {
  const PlotDetailScreen({
    super.key,
    this.plotActions,
    this.cropLabel,
    required this.plot,
    required this.authService,
    required this.plotRepository,
    required this.soilRepository,
  });

  final Plot plot;
  final String? cropLabel;
  final Widget Function(Plot)? plotActions;
  final AuthService authService;
  final PlotRepository plotRepository;
  final SoilRepository soilRepository;

  @override
  State<PlotDetailScreen> createState() => _PlotDetailScreenState();
}

class _PlotDetailScreenState extends State<PlotDetailScreen> {
  late final Stream<SoilRecord?> _latestSoilRecord = widget.soilRepository
      .watchLatestRecord(
        ownerId: widget.plot.ownerId,
        parcelId: widget.plot.id,
      );

  Plot get plot => widget.plot;

  Future<void> _confirmAndDelete(BuildContext context) async {
    final confirmed = await confirmDeletion(
      context,
      'Brisanje parcele',
      'Želite li obrisati parcelu "${plot.name}"?',
    );
    if (confirmed == true) {
      await widget.plotRepository.deletePlot(plot.id);
      if (!context.mounted) return;
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppTopBar(
        title: plot.name,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Uredi',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlotFormScreen(
                    authService: widget.authService,
                    plotRepository: widget.plotRepository,
                    plotToEdit: plot,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: Icon(
              Icons.delete_outline,
              color: Theme.of(context).colorScheme.error,
            ),
            tooltip: 'Obriši',
            onPressed: () => _confirmAndDelete(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: AppSpace.page,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeading('Detalji parcele'),
            AppCard(
              child: Column(
                children: [
                  if (widget.cropLabel != null) ...[
                    _buildDetailRow(
                      Icons.grass,
                      'Trenutna kultura',
                      widget.cropLabel!,
                    ),
                    const SizedBox(height: AppSpace.md),
                  ],
                  _buildDetailRow(
                    Icons.location_on,
                    'Lokacija',
                    plot.locationName,
                  ),
                  const SizedBox(height: AppSpace.md),
                  _buildDetailRow(
                    Icons.straighten,
                    'Površina',
                    '${plot.areaHa} ha',
                  ),
                  const SizedBox(height: AppSpace.md),
                  _buildDetailRow(Icons.terrain, 'Tip tla', plot.soilType),
                  const SizedBox(height: AppSpace.md),
                  _buildDetailRow(
                    Icons.map,
                    'Koordinate',
                    'Lat: ${plot.coordinates.latitude}, Lng: ${plot.coordinates.longitude}',
                  ),
                ],
              ),
            ),
            if (widget.plotActions != null) widget.plotActions!(plot),
            const SizedBox(height: AppSpace.xxl),
            StreamBuilder<SoilRecord?>(
              stream: _latestSoilRecord,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const SoilRecommendationsUnavailable();
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const AppLoading();
                }
                return SoilRecommendationsSection(record: snapshot.data);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: AppSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: AppSpace.xs),
              Text(value, style: Theme.of(context).textTheme.bodyLarge),
            ],
          ),
        ),
      ],
    );
  }
}
