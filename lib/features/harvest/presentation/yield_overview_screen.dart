
import 'package:flutter/material.dart';

import '../../../shared/formatters/date_format.dart';
import '../../../shared/models/crop.dart';
import '../../../shared/models/harvest.dart';
import '../../../shared/models/planting.dart';
import '../../../shared/widgets/app_components.dart';
import '../../plots/domain/plot_model.dart';
import '../domain/harvest_form_validator.dart';
import '../domain/yield_service.dart';
import '../domain/yield_summary.dart';

class YieldOverviewScreen extends StatefulWidget {
  const YieldOverviewScreen({
    super.key,
    required this.ownerId,
    required this.harvests,
    required this.plantings,
    required this.plots,
    required this.crops,
  });

  final String ownerId;
  final List<Harvest> harvests;
  final List<Planting> plantings;
  final List<Plot> plots;
  final List<Crop> crops;

  @override
  State<YieldOverviewScreen> createState() =>
      _YieldOverviewScreenState();
}

class _YieldOverviewScreenState
    extends State<YieldOverviewScreen> {
  final _yieldService = const YieldService();

  late DateTimeRange _period;

  @override
  void initState() {
    super.initState();
    _period = _currentYear();
  }

  DateTimeRange _currentYear() {
    final year = DateTime.now().year;

    return DateTimeRange(
      start: DateTime(year, 1, 1),
      end: DateTime(year, 12, 31),
    );
  }

  Future<void> _selectPeriod() async {
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      initialDateRange: _period,
      helpText: 'Odaberite razdoblje',
    );

    if (selected != null && mounted) {
      setState(() {
        _period = selected;
      });
    }
  }

  String _formatQuantity(double quantityKg) {
    final value = HarvestFormValidator.formatFromKilograms(
      quantityKg,
      HarvestQuantityUnit.kg,
    );

    return '$value kg';
  }

  Widget _summaryCard({
    required String title,
    required YieldSummary summary,
    bool showYield = true,
  }) {
    final yieldValue = summary.yieldTonnesPerHa;

    return AppCard(
      margin: AppSpace.tile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            'Ukupna količina: '
                '${_formatQuantity(summary.totalQuantityKg)}',
          ),
          if (showYield) ...[
            const SizedBox(height: AppSpace.xs),
            if (yieldValue != null) ...[
              Text(
                'Površina: '
                    '${summary.areaHa!.toStringAsFixed(2)} ha',
              ),
              Text(
                'Prinos: ${yieldValue.toStringAsFixed(2)} t/ha',
              ),
            ] else
              const Text(
                'Površina nije unesena. '
                    'Prinos po hektaru nije moguće izračunati.',
              ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _yieldService.calculate(
      harvests: widget.harvests,
      plantings: widget.plantings,
      ownerId: widget.ownerId,
      from: _period.start,
      to: _period.end,
    );

    final cropsById = {
      for (final crop in widget.crops) crop.id: crop,
    };

    final plotsById = {
      for (final plot in widget.plots) plot.id: plot,
    };

    return Scaffold(
      appBar: const AppTopBar(title: 'Pregled prinosa'),
      body: Column(
        children: [
          AppCard(
            margin: AppSpace.tile,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Odabrano razdoblje',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpace.sm),
                OutlinedButton.icon(
                  onPressed: _selectPeriod,
                  icon: const Icon(Icons.calendar_today),
                  label: Text(
                    '${formatShortDate(_period.start)} – '
                        '${formatShortDate(_period.end)}',
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _period = _currentYear();
                    });
                  },
                  child: const Text('Tekuća godina'),
                ),
              ],
            ),
          ),
          Expanded(
            child: result.isEmpty
                ? const Center(
              child: Padding(
                padding: AppSpace.page,
                child: Text(
                  'Nema evidentiranih berbi '
                      'za odabrano razdoblje.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
                : ListView(
              padding: AppSpace.page,
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      const Text('Ukupno ubrano'),
                      const SizedBox(height: AppSpace.sm),
                      Text(
                        _formatQuantity(
                          result.totalQuantityKg,
                        ),
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                Text(
                  'Prinos po kulturama',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge,
                ),
                const SizedBox(height: AppSpace.sm),
                ...result.byCrop.map(
                      (summary) => _summaryCard(
                    title: cropsById[summary.cropId]?.name ??
                        'Nepoznata kultura',
                    summary: summary,
                    showYield: false,
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                Text(
                  'Prinos po parcelama',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge,
                ),
                const SizedBox(height: AppSpace.sm),
                ...result.byParcel.map(
                      (summary) => _summaryCard(
                    title: plotsById[summary.parcelId]?.name ??
                        'Nepoznata parcela',
                    summary: summary,
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                Text(
                  'Prinos po kulturi i parceli',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge,
                ),
                const SizedBox(height: AppSpace.sm),
                ...result.byCropAndParcel.map(
                      (summary) => _summaryCard(
                    title:
                    '${cropsById[summary.cropId]?.name ?? 'Nepoznata kultura'}'
                        ' · '
                        '${plotsById[summary.parcelId]?.name ?? 'Nepoznata parcela'}',
                    summary: summary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
