import 'package:flutter/material.dart';

import '../../../shared/formatters/date_format.dart';
import '../../../shared/models/crop.dart';
import '../../../shared/models/harvest.dart';
import '../../../shared/models/planting.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_components.dart';
import '../../auth/domain/auth_service.dart';
import '../../crops/domain/crop_catalog_data_source.dart';
import '../../plantings/domain/planting_repository.dart';
import '../../plantings/domain/planting_stage.dart';
import '../../plots/domain/plot_model.dart';
import '../../plots/domain/plot_repository.dart';
import '../domain/harvest_repository.dart';
import 'harvest_form_screen.dart';
import 'yield_overview_screen.dart';

enum _HarvestPeriodFilter {
  all('Sva razdoblja'),
  last30Days('Zadnjih 30 dana'),
  last90Days('Zadnjih 90 dana'),
  thisYear('Ova godina');

  const _HarvestPeriodFilter(this.label);
  final String label;
}

class _HarvestScreenData {
  const _HarvestScreenData({
    required this.harvests,
    required this.plantings,
    required this.plots,
    required this.crops,
  });

  final List<Harvest> harvests;
  final List<Planting> plantings;
  final List<Plot> plots;
  final List<Crop> crops;
}

class HarvestListScreen extends StatefulWidget {
  const HarvestListScreen({
    super.key,
    this.parcelId,
    required this.authService,
    required this.plotRepository,
    required this.plantingRepository,
    required this.harvestRepository,
    required this.cropDataSource,
  });

  final String? parcelId;
  final AuthService authService;
  final PlotRepository plotRepository;
  final PlantingRepository plantingRepository;
  final HarvestRepository harvestRepository;
  final CropCatalogDataSource cropDataSource;

  @override
  State<HarvestListScreen> createState() => _HarvestListScreenState();
}

class _HarvestListScreenState extends State<HarvestListScreen> {
  Future<_HarvestScreenData>? _dataFuture;
  String? _selectedParcelId;
  String? _selectedCropId;
  _HarvestPeriodFilter _selectedPeriod = _HarvestPeriodFilter.all;

  @override
  void initState() {
    super.initState();
    _selectedParcelId = widget.parcelId;
    _refresh();
  }

  void _refresh() {
    final user = widget.authService.currentUser;
    if (user == null) {
      setState(() {
        _dataFuture = null;
      });
      return;
    }

    final future = _loadAll(user.uid);
    setState(() {
      _dataFuture = future;
    });
  }

  Future<_HarvestScreenData> _loadAll(String ownerId) async {
    final results = await Future.wait<dynamic>([
      widget.harvestRepository.watchHarvests(ownerId).first,
      widget.plantingRepository.watchPlantings(ownerId).first,
      widget.plotRepository.watchPlots(ownerId).first,
      widget.cropDataSource.loadCrops(),
    ]);

    return _HarvestScreenData(
      harvests: results[0] as List<Harvest>,
      plantings: results[1] as List<Planting>,
      plots: results[2] as List<Plot>,
      crops: results[3] as List<Crop>,
    );
  }

  String _formatQuantity(double kg) {
    if (kg >= 1000) {
      final tons = (kg / 1000).toStringAsFixed(2);
      return '$tons t (${kg.toStringAsFixed(0)} kg)';
    }
    return '${kg.toStringAsFixed(1)} kg';
  }

  String _plantingLabel({
    required Planting planting,
    required Map<String, Crop> crops,
    required Map<String, Plot> plots,
  }) {
    final cropName = crops[planting.cropId]?.name ?? planting.cropId;
    final plotName = plots[planting.parcelId]?.name;
    final stage = PlantingStage.labelOf(planting.stage);
    if (plotName != null) {
      return '$cropName · $plotName ($stage)';
    }
    return '$cropName · ${planting.seasonYear} ($stage)';
  }

  bool _matchesPeriod(DateTime harvestedAt, DateTime now) {
    final harvestDay = DateTime(
      harvestedAt.year,
      harvestedAt.month,
      harvestedAt.day,
    );
    final today = DateTime(now.year, now.month, now.day);

    switch (_selectedPeriod) {
      case _HarvestPeriodFilter.all:
        return true;
      case _HarvestPeriodFilter.last30Days:
        final threshold = today.subtract(const Duration(days: 30));
        return !harvestDay.isBefore(threshold);
      case _HarvestPeriodFilter.last90Days:
        final threshold = today.subtract(const Duration(days: 90));
        return !harvestDay.isBefore(threshold);
      case _HarvestPeriodFilter.thisYear:
        return harvestDay.year == today.year;
    }
  }

  bool get _hasActiveFilters {
    final parcelFilterActive =
        widget.parcelId == null && _selectedParcelId != null;
    return parcelFilterActive ||
        _selectedCropId != null ||
        _selectedPeriod != _HarvestPeriodFilter.all;
  }

  void _resetFilters() {
    setState(() {
      if (widget.parcelId == null) {
        _selectedParcelId = null;
      }
      _selectedCropId = null;
      _selectedPeriod = _HarvestPeriodFilter.all;
    });
  }

  Future<void> _openForm({
    required String ownerId,
    required List<Planting> plantings,
    required Map<String, double> parcelAreaById,
    required String Function(Planting) plantingLabelBuilder,
    Harvest? harvestToEdit,
  }) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => HarvestFormScreen(
          harvestRepository: widget.harvestRepository,
          ownerId: ownerId,
          plantings: plantings,
          parcelAreaById: parcelAreaById,
          plantingLabelBuilder: plantingLabelBuilder,
          harvestToEdit: harvestToEdit,
        ),
      ),
    );
    if (saved == true && mounted) {
      _refresh();
    }
  }

  Future<void> _deleteHarvest(Harvest harvest) async {
    final confirmed = await confirmDeletion(
      context,
      'Brisanje berbe',
      'Želite li obrisati zapis berbe (${_formatQuantity(harvest.quantityKg)})?',
    );
    if (confirmed == true) {
      await widget.harvestRepository.deleteHarvest(harvest.id);
      if (mounted) {
        _refresh();
      }
    }
  }

  Widget _buildFiltersCard({
    required List<Plot> plots,
    required List<Crop> crops,
    required int totalCount,
    required int filteredCount,
  }) {
    final effectiveParcelId = widget.parcelId ?? _selectedParcelId;
    final validParcelId = plots.any((p) => p.id == effectiveParcelId)
        ? effectiveParcelId
        : null;
    final validCropId = crops.any((c) => c.id == _selectedCropId)
        ? _selectedCropId
        : null;

    return AppCard(
      margin: AppSpace.tile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Filteri ($filteredCount / $totalCount)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (_hasActiveFilters)
                TextButton(
                  onPressed: _resetFilters,
                  child: const Text('Poništi'),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          if (widget.parcelId == null) ...[
            DropdownButtonFormField<String?>(
              value: validParcelId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Parcela',
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Sve parcele'),
                ),
                ...plots.map(
                      (plot) => DropdownMenuItem<String?>(
                    value: plot.id,
                    child: Text(
                      plot.name,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() => _selectedParcelId = value);
              },
            ),
            const SizedBox(height: AppSpace.sm),
          ],
          DropdownButtonFormField<String?>(
            value: validCropId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Kultura',
              isDense: true,
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Sve kulture'),
              ),
              ...crops.map(
                    (crop) => DropdownMenuItem<String?>(
                  value: crop.id,
                  child: Text(
                    crop.name,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (value) {
              setState(() => _selectedCropId = value);
            },
          ),
          const SizedBox(height: AppSpace.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _HarvestPeriodFilter.values.map((period) {
                final selected = _selectedPeriod == period;
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpace.xs),
                  child: ChoiceChip(
                    label: Text(period.label),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _selectedPeriod = period);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authService.currentUser;
    if (user == null || _dataFuture == null) {
      return const Scaffold(
        appBar: AppTopBar(title: 'Berba i prinos'),
        body: Center(child: Text('Korisnik nije prijavljen.')),
      );
    }

    return FutureBuilder<_HarvestScreenData>(
      future: _dataFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: const AppTopBar(title: 'Berba i prinos'),
            body: Center(
              child: Padding(
                padding: AppSpace.page,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Greška pri učitavanju: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpace.md),
                    AppButton(
                      variant: AppButtonVariant.secondary,
                      onPressed: _refresh,
                      text: 'Pokušaj ponovno',
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Scaffold(
            appBar: AppTopBar(title: 'Berba i prinos'),
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data!;
        final plotsById = {for (final p in data.plots) p.id: p};
        final parcelAreaById = {for (final p in data.plots) p.id: p.areaHa};
        final cropsById = {for (final c in data.crops) c.id: c};
        final plantingById = {for (final p in data.plantings) p.id: p};

        final activeParcelFilter = widget.parcelId ?? _selectedParcelId;
        final now = DateTime.now();

        final title = widget.parcelId == null
            ? 'Berba i prinos'
            : 'Berba · ${plotsById[widget.parcelId]?.name ?? 'Parcela'}';

        final baseHarvests = widget.parcelId == null
            ? data.harvests
            : data.harvests.where((h) => h.parcelId == widget.parcelId).toList();

        final filteredHarvests = baseHarvests.where((h) {
          if (activeParcelFilter != null && h.parcelId != activeParcelFilter) {
            return false;
          }

          if (_selectedCropId != null) {
            final planting = plantingById[h.plantingId];
            if (planting?.cropId != _selectedCropId) {
              return false;
            }
          }

          if (!_matchesPeriod(h.harvestedAt.toDate(), now)) {
            return false;
          }

          return true;
        }).toList()
          ..sort((a, b) => b.harvestedAt.compareTo(a.harvestedAt));

        final availablePlantings = activeParcelFilter == null
            ? data.plantings
            : data.plantings
            .where((p) => p.parcelId == activeParcelFilter)
            .toList();

        final formPlantings =
        availablePlantings.isNotEmpty ? availablePlantings : data.plantings;

        return Scaffold(
          appBar: AppTopBar(title: title),
          body: Column(
            children: [

              Padding(
                padding: AppSpace.page,
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.bar_chart),
                    label: const Text('Pregled prinosa'),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => YieldOverviewScreen(
                            ownerId: user.uid,
                            harvests: baseHarvests,
                            plantings: data.plantings,
                            plots: data.plots,
                            crops: data.crops,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              _buildFiltersCard(
                plots: data.plots,
                crops: data.crops,
                totalCount: baseHarvests.length,
                filteredCount: filteredHarvests.length,
              ),
              Expanded(
                child: filteredHarvests.isEmpty
                    ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.xl),
                    child: Text(
                      _hasActiveFilters
                          ? 'Nema berbi za odabrane filtere.'
                          : 'Nemate evidentiranih berbi.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
                    : ListView.builder(
                  padding:
                  const EdgeInsets.symmetric(vertical: AppSpace.sm),
                  itemCount: filteredHarvests.length,
                  itemBuilder: (context, index) {
                    final harvest = filteredHarvests[index];
                    final planting = plantingById[harvest.plantingId];
                    final cropName = planting != null
                        ? (cropsById[planting.cropId]?.name ??
                        planting.cropId)
                        : 'Sadnja';
                    final plantingText = planting != null
                        ? _plantingLabel(
                      planting: planting,
                      crops: cropsById,
                      plots: plotsById,
                    )
                        : 'Sadnja nije pronađena';
                    final parcelName =
                        plotsById[harvest.parcelId]?.name ??
                            'Nepoznata parcela';
                    final dateText =
                    formatShortDate(harvest.harvestedAt.toDate());

                    return AppCard(
                      padding: EdgeInsets.zero,
                      margin: AppSpace.tile,
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.agriculture),
                        ),
                        title: Text(
                          '${_formatQuantity(harvest.quantityKg)} • $cropName',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        subtitle: Text(
                          harvest.note.isEmpty
                              ? '$plantingText\n$parcelName • $dateText'
                              : '$plantingText\n$parcelName • $dateText • ${harvest.note}',
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              tooltip: 'Uredi',
                              onPressed: () {
                                final editPlantings = <Planting>[
                                  ...formPlantings,
                                  if (planting != null &&
                                      !formPlantings.any(
                                            (p) => p.id == planting.id,
                                      ))
                                    planting,
                                ];
                                _openForm(
                                  ownerId: user.uid,
                                  plantings: editPlantings,
                                  parcelAreaById: parcelAreaById,
                                  plantingLabelBuilder: (p) =>
                                      _plantingLabel(
                                        planting: p,
                                        crops: cropsById,
                                        plots: plotsById,
                                      ),
                                  harvestToEdit: harvest,
                                );
                              },
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.delete_outline,
                                color:
                                Theme.of(context).colorScheme.error,
                              ),
                              tooltip: 'Obriši',
                              onPressed: () => _deleteHarvest(harvest),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _openForm(
              ownerId: user.uid,
              plantings: formPlantings,
              parcelAreaById: parcelAreaById,
              plantingLabelBuilder: (p) => _plantingLabel(
                planting: p,
                crops: cropsById,
                plots: plotsById,
              ),
            ),
            tooltip: 'Evidentiraj berbu',
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}
