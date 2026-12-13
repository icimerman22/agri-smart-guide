import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/app_components.dart';
import 'package:flutter/material.dart';

import '../../../shared/models/crop.dart';
import '../domain/crop_catalog_data_source.dart';
import 'crop_detail_screen.dart';

class CropCatalogScreen extends StatefulWidget {
  final CropCatalogDataSource dataSource;

  const CropCatalogScreen({super.key, required this.dataSource});

  @override
  State<CropCatalogScreen> createState() => _CropCatalogScreenState();
}

class _CropCatalogScreenState extends State<CropCatalogScreen> {
  late Future<List<Crop>> _cropsFuture;

  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadCrops();
  }

  void _loadCrops() {
    _cropsFuture = widget.dataSource.loadCrops();
  }

  void _retry() {
    setState(_loadCrops);
  }

  void _openDetails(Crop crop) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CropDetailScreen(crop: crop)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'Katalog kultura'),
      body: Column(
        children: [
          Padding(
            padding: AppSpace.page,
            child: AppTextField(
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.trim().toLowerCase();
                });
              },
              labelText: 'Pretraži kulture',
              hintText: 'Npr. rajčica, paprika...',
              icon: Icons.search,
            ),
          ),

          Expanded(
            child: FutureBuilder<List<Crop>>(
              future: _cropsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const AppLoading();
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline, size: 48),
                          const SizedBox(height: AppSpace.md),
                          const Text(
                            'Nije moguće učitati katalog kultura.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpace.md),
                          AppButton(
                            onPressed: _retry,
                            icon: Icons.refresh,
                            text: 'Pokušaj ponovno',
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final allCrops = snapshot.data ?? <Crop>[];

                final filteredCrops = allCrops.where((crop) {
                  final searchText = '${crop.name} ${crop.description}'
                      .toLowerCase();

                  return searchText.contains(_searchQuery);
                }).toList();

                if (filteredCrops.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.search_off, size: 48),
                          const SizedBox(height: AppSpace.md),
                          Text(
                            allCrops.isEmpty
                                ? 'Nema dostupnih kultura.'
                                : 'Nema rezultata za ovu pretragu.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.lg,
                    0,
                    AppSpace.lg,
                    AppSpace.lg,
                  ),
                  itemCount: filteredCrops.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpace.sm),
                  itemBuilder: (context, index) {
                    final crop = filteredCrops[index];

                    final imageUrl = crop.imageUrl;

                    final plantingPeriod = crop.plantingPeriod?.trim();

                    return AppCard(
                      padding: EdgeInsets.zero,

                      child: ListTile(
                        contentPadding: const EdgeInsets.all(AppSpace.md),
                        leading: CircleAvatar(
                          radius: 26,
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primaryContainer,
                          child: imageUrl == null || imageUrl.trim().isEmpty
                              ? const Icon(Icons.eco_outlined)
                              : ClipOval(
                                  child: Image.network(
                                    imageUrl,
                                    width: 52,
                                    height: 52,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Icon(Icons.eco_outlined);
                                    },
                                  ),
                                ),
                        ),
                        title: Text(
                          crop.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: AppSpace.xs),
                          child: Text(
                            'Sadnja: ${plantingPeriod == null || plantingPeriod.isEmpty ? 'Nije navedeno' : plantingPeriod}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _openDetails(crop),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
