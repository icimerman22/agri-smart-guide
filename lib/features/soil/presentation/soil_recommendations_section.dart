import 'package:flutter/material.dart';

import '../../../shared/formatters/date_format.dart';
import '../../../shared/widgets/app_card.dart';
import '../domain/recommendations/soil_recommendation.dart';
import '../domain/recommendations/soil_recommendation_service.dart';
import '../domain/soil_record.dart';
import 'soil_recommendation_keys.dart';

class SoilRecommendationsSection extends StatelessWidget {
  const SoilRecommendationsSection({
    super.key,
    required this.record,
    this.service = const SoilRecommendationService(),
  });

  final SoilRecord? record;
  final SoilRecommendationService service;

  @override
  Widget build(BuildContext context) {
    final record = this.record;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      key: SoilRecommendationKeys.section,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Preporuke za tlo', style: textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Preporuke su orijentacijske i izračunate za srednje teško tlo. '
          'Ne zamjenjuju stručnu analizu tla.',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        if (record == null)
          const AppCard(
            key: SoilRecommendationKeys.empty,
            child: Text(
              'Za ovu parcelu još nema podataka o tlu. '
              'Unesite mjerenje kako biste dobili preporuke.',
            ),
          )
        else
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mjerenje od ${formatShortDate(record.measuredAt.toDate())}',
                  key: SoilRecommendationKeys.measuredAt,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                for (final recommendation in service.recommend(record)) ...[
                  const Divider(height: 16),
                  _RecommendationTile(recommendation: recommendation),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class SoilRecommendationsUnavailable extends StatelessWidget {
  const SoilRecommendationsUnavailable({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Preporuke za tlo', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const AppCard(
          key: SoilRecommendationKeys.error,
          child: Text('Podatke o tlu trenutno nije moguće učitati.'),
        ),
      ],
    );
  }
}

class _RecommendationTile extends StatelessWidget {
  const _RecommendationTile({required this.recommendation});

  final SoilRecommendation recommendation;

  @override
  Widget build(BuildContext context) {
    final color = soilLevelColor(context, recommendation.level);
    final textTheme = Theme.of(context).textTheme;

    return Row(
      key: SoilRecommendationKeys.item(recommendation.type),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(soilTypeIcon(recommendation.type), color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(recommendation.type.label, style: textTheme.labelLarge),
                  _Badge(label: recommendation.level.label, color: color),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                recommendation.message,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(recommendation.reason, style: textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 12)),
    );
  }
}

Color soilLevelColor(BuildContext context, SoilRecommendationLevel level) {
  final scheme = Theme.of(context).colorScheme;
  return switch (level) {
    SoilRecommendationLevel.required => scheme.error,
    SoilRecommendationLevel.monitor => Colors.orange.shade800,
    SoilRecommendationLevel.notRequired => scheme.primary,
  };
}

IconData soilTypeIcon(SoilRecommendationType type) {
  return switch (type) {
    SoilRecommendationType.irrigation => Icons.water_drop,
    SoilRecommendationType.fertilization => Icons.science,
  };
}
