import '../../../shared/widgets/app_components.dart';
import 'package:flutter/material.dart';

import '../../../shared/models/crop.dart';

class CropDetailScreen extends StatelessWidget {
  final Crop crop;

  const CropDetailScreen({super.key, required this.crop});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppTopBar(title: crop.name),
      body: SafeArea(
        child: ListView(
          padding: AppSpace.page,
          children: [
            Container(
              height: 180,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(AppSpace.lg),
              ),

              child: crop.imageUrl == null
                  ? Icon(Icons.eco, size: 72, color: colors.onPrimaryContainer)
                  : Image.network(
                      crop.imageUrl!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.eco,
                          size: 72,
                          color: colors.onPrimaryContainer,
                        );
                      },
                    ),
            ),
            const SizedBox(height: AppSpace.section),
            Text(crop.name, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: AppSpace.sm),
            Text(
              crop.description,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpace.xl),
            _CropInfoCard(
              icon: Icons.calendar_month_outlined,
              title: 'Preporučeno razdoblje sadnje',
              value: crop.plantingPeriodText,
            ),
            _CropInfoCard(
              icon: Icons.wb_sunny_outlined,
              title: 'Uvjeti uzgoja',
              value: crop.growingConditionsText,
            ),
            _CropInfoCard(
              icon: Icons.schedule,
              title: 'Okvirno trajanje uzgoja',
              value: '${crop.growthDays} dana',
            ),
            _CropInfoCard(
              icon: Icons.water_drop_outlined,
              title: 'Potrebe za vodom',
              value: crop.waterRequirement,
            ),
            const SizedBox(height: AppSpace.md),
            Text(
              'Podaci su informativni. Uvjeti uzgoja mogu '
              'ovisiti o sorti, lokaciji i vremenskim prilikama.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _CropInfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _CropInfoCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.only(bottom: AppSpace.md),
      child: Padding(
        padding: AppSpace.page,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: AppSpace.sm),
                  Text(value),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
