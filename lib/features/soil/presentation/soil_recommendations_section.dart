import '../../../shared/widgets/app_components.dart';
import 'package:flutter/material.dart';

import '../../../shared/formatters/date_format.dart';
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
        const SizedBox(height: AppSpace.xs),
        Text(
          'Preporuke su orijentacijske i izračunate za srednje teško tlo. '
          'Ne zamjenjuju stručnu analizu tla.',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpace.sm),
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
                  style: Theme.of(context).textTheme.titleMedium,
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
        const SizedBox(height: AppSpace.sm),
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
        const SizedBox(width: AppSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(recommendation.type.label, style: textTheme.labelLarge),
                  RecommendationBadge(
                    label: recommendation.level.label,
                    color: color,
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                recommendation.message,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(recommendation.reason, style: textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

Color soilLevelColor(BuildContext context, SoilRecommendationLevel level) {
  final scheme = Theme.of(context).colorScheme;
  return switch (level) {
    SoilRecommendationLevel.required => scheme.error,
    SoilRecommendationLevel.monitor => scheme.tertiary,
    SoilRecommendationLevel.notRequired => scheme.primary,
  };
}

IconData soilTypeIcon(SoilRecommendationType type) {
  return switch (type) {
    SoilRecommendationType.irrigation => Icons.water_drop,
    SoilRecommendationType.fertilization => Icons.science,
  };
}
