import '../../../shared/widgets/app_components.dart';
import 'package:flutter/material.dart';
import '../../../shared/formatters/date_format.dart';
import '../../plots/domain/plot_model.dart';
import '../../recommendations/domain/weather_recommendation_service.dart';
import '../../recommendations/presentation/recommendations_section.dart';
import '../domain/weather_code_mapper.dart';
import '../domain/weather_model.dart';
import '../domain/weather_repository.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({
    super.key,
    required this.weatherRepository,
    this.initialPlot,
    this.onSelect,
    this.sharedForecast,
    this.onRefresh,
    this.availablePlots = const [],
    this.plotsStream,
    this.recommendationService = const WeatherRecommendationService(),
  });

  final WeatherRepository weatherRepository;

  /// Računa preporuke iz učitane prognoze (ASG-28). Zadano koristi registar
  /// pravila, a testovi mogu predati servis s vlastitim pravilima.
  final WeatherRecommendationService recommendationService;
  final Plot? initialPlot;
  final ValueChanged<Plot>? onSelect;
  final Future<WeatherForecast>? sharedForecast;
  final VoidCallback? onRefresh;
  final List<Plot> availablePlots;
  final Stream<List<Plot>>? plotsStream;

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  Plot? _selectedPlot;
  Future<WeatherForecast>? _forecastFuture;

  @override
  void initState() {
    super.initState();
    _selectedPlot =
        widget.initialPlot ??
        (widget.availablePlots.isNotEmpty ? widget.availablePlots.first : null);
    if (widget.sharedForecast == null) {
      _loadForecast();
    } else {
      _forecastFuture = widget.sharedForecast;
    }
  }

  @override
  void didUpdateWidget(WeatherScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sharedForecast != null) {
      _selectedPlot = widget.initialPlot;
      _forecastFuture = widget.sharedForecast;
    }
  }

  double get _latitude => _selectedPlot?.coordinates.latitude ?? 45.815;
  double get _longitude => _selectedPlot?.coordinates.longitude ?? 15.981;

  String get _locationLabel {
    if (_selectedPlot == null) {
      return 'Zadana lokacija ($_latitude,$_longitude)';
    }
    if (_selectedPlot!.locationName.isNotEmpty) {
      return '${_selectedPlot!.name} •${_selectedPlot!.locationName}';
    }
    return _selectedPlot!.name;
  }

  void _loadForecast() {
    setState(() {
      _forecastFuture = widget.weatherRepository.getForecast(
        latitude: _latitude,
        longitude: _longitude,
      );
    });
  }

  Widget _buildPlotSelector(List<Plot> plots) {
    if (plots.isEmpty) return const SizedBox.shrink();

    final currentSelection = plots.contains(_selectedPlot)
        ? _selectedPlot
        : plots.first;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: DropdownButtonFormField<Plot>(
        // initialValue is only read when the field is created, so the key
        // recreates the field whenever the shown plot changes (e.g. the
        // selected plot was deleted and the first one is used instead).
        key: ValueKey(currentSelection?.id),
        initialValue: currentSelection,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Odaberi parcelu / lokaciju',
          border: OutlineInputBorder(),
        ),
        items: plots
            .map(
              (plot) => DropdownMenuItem<Plot>(
                value: plot,
                child: Text(
                  plot.locationName.isNotEmpty
                      ? '${plot.name} (${plot.locationName})'
                      : plot.name,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (plot) {
          if (plot == null) return;
          if (widget.onSelect != null) {
            widget.onSelect!(plot);
            return;
          }
          setState(() {
            _selectedPlot = plot;
          });
          _loadForecast();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vremenska prognoza'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Osvježi prognozu',
            onPressed: widget.onRefresh ?? _loadForecast,
          ),
        ],
      ),
      body: Column(
        children: [
          if (widget.plotsStream != null)
            StreamBuilder<List<Plot>>(
              stream: widget.plotsStream,
              initialData: widget.availablePlots,
              builder: (context, snapshot) {
                final plots = snapshot.data ?? widget.availablePlots;
                if (_selectedPlot == null && plots.isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    setState(() {
                      _selectedPlot = plots.first;
                    });
                    _loadForecast();
                  });
                }
                return _buildPlotSelector(plots);
              },
            )
          else
            _buildPlotSelector(widget.availablePlots),
          Expanded(
            child: FutureBuilder<WeatherForecast>(
              future: _forecastFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const AppLoading();
                }

                if (snapshot.hasError) {
                  final errorMessage = snapshot.error is WeatherException
                      ? snapshot.error.toString()
                      : 'Nije moguće dohvatiti vremenske podatke.';
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.cloud_off,
                            size: 56,
                            color: Colors.redAccent,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            errorMessage,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: widget.onRefresh ?? _loadForecast,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Pokušaj ponovno'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final forecast = snapshot.data;
                if (forecast == null) {
                  return const Center(
                    child: Text('Nema dostupnih vremenskih podataka.'),
                  );
                }

                final current = forecast.current;
                final currentDescription = WeatherCodeMapper.describe(
                  current.weatherCode,
                );
                final currentIcon = WeatherCodeMapper.iconFor(
                  current.weatherCode,
                );

                return RefreshIndicator(
                  onRefresh: () async {
                    if (widget.onRefresh != null) {
                      widget.onRefresh!();
                      await WidgetsBinding.instance.endOfFrame;
                    } else {
                      _loadForecast();
                    }
                    try {
                      await _forecastFuture;
                    } catch (_) {
                      /* FutureBuilder displays the error. */
                    }
                  },
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _locationLabel,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(
                                    currentIcon,
                                    size: 48,
                                    color: Colors.green.shade700,
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${current.temperature.toStringAsFixed(1)} °C',
                                          style: const TextStyle(
                                            fontSize: 32,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          currentDescription,
                                          style: const TextStyle(fontSize: 16),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (current.windSpeed != null) ...[
                                const SizedBox(height: 12),
                                Text(
                                  'Vjetar: ${current.windSpeed!.toStringAsFixed(1)} km/h',
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Višednevna prognoza',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...forecast.daily.map((dayItem) {
                        final description = WeatherCodeMapper.describe(
                          dayItem.weatherCode,
                        );
                        final icon = WeatherCodeMapper.iconFor(
                          dayItem.weatherCode,
                        );
                        return AppCard(
                          padding: EdgeInsets.zero,
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: Icon(icon, color: Colors.green.shade700),
                            title: Text(
                              formatShortDate(dayItem.date),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(description),
                            trailing: Text(
                              '${dayItem.maxTemperature.toStringAsFixed(0)}° /${dayItem.minTemperature.toStringAsFixed(0)}°',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 20),
                      RecommendationsSection(
                        days: widget.recommendationService.recommend(forecast),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
