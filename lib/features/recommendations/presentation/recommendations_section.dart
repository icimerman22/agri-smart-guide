import 'package:flutter/material.dart';

import '../../../shared/formatters/date_format.dart';
import '../../../shared/widgets/app_card.dart';
import '../domain/weather_recommendation.dart';
import '../domain/weather_recommendation_service.dart';
import 'recommendation_keys.dart';

/// Sekcija "Preporuke" s preporukama po danima prognoze.
///
/// Widget samo prikazuje gotove preporuke; računa ih
/// [WeatherRecommendationService].
class RecommendationsSection extends StatelessWidget {
  const RecommendationsSection({super.key, required this.days});

  final List<DailyRecommendations> days;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: RecommendationKeys.section,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Preporuke', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Orijentacijske preporuke prema prognozi za odabranu lokaciju.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        if (days.isEmpty)
          const AppCard(
            key: RecommendationKeys.empty,
            child: Text('Nema posebnih preporuka za ovo razdoblje.'),
          )
        else
          for (final day in days) _DayCard(day: day),
      ],
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day});

  final DailyRecommendations day;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: RecommendationKeys.day(day.date),
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              formatShortDate(day.date),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            for (final recommendation in day.recommendations) ...[
              const Divider(height: 16),
              _RecommendationTile(recommendation: recommendation),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecommendationTile extends StatelessWidget {
  const _RecommendationTile({required this.recommendation});

  final WeatherRecommendation recommendation;

  @override
  Widget build(BuildContext context) {
    final color = levelColor(context, recommendation.level);
    final textTheme = Theme.of(context).textTheme;

    return Row(
      key: RecommendationKeys.item(
        recommendation.date,
        recommendation.activity,
      ),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(activityIcon(recommendation.activity), color: color),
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
                  Text(
                    recommendation.activity.label,
                    style: textTheme.labelLarge,
                  ),
                  _Badge(label: recommendation.level.label, color: color),
                  if (recommendation.basedOnIncompleteData)
                    _Badge(
                      key: RecommendationKeys.incomplete(
                        recommendation.date,
                        recommendation.activity,
                      ),
                      label: 'Nepotpuni podaci',
                      color: Theme.of(context).colorScheme.outline,
                    ),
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
  const _Badge({super.key, required this.label, required this.color});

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

/// Boja razine: crvena za odgodu, narančasta za oprez, zelena za povoljno.
Color levelColor(BuildContext context, RecommendationLevel level) {
  final scheme = Theme.of(context).colorScheme;
  return switch (level) {
    RecommendationLevel.avoid => scheme.error,
    RecommendationLevel.caution => Colors.orange.shade800,
    RecommendationLevel.favorable => scheme.primary,
  };
}

/// Ikona aktivnosti.
IconData activityIcon(RecommendationActivity activity) {
  return switch (activity) {
    RecommendationActivity.spraying => Icons.sanitizer,
    RecommendationActivity.irrigation => Icons.water_drop,
    RecommendationActivity.frostProtection => Icons.ac_unit,
    RecommendationActivity.fieldWork => Icons.agriculture,
  };
}
