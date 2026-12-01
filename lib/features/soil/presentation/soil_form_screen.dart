
import 'package:flutter/material.dart';

import '../../auth/domain/auth_service.dart';
import '../../plots/data/plot_repository.dart';
import '../../plots/domain/plot_model.dart';

class SoilFormScreen extends StatefulWidget {
  const SoilFormScreen({
    super.key,
    required this.authService,
    required this.plotRepository,
  });

  final AuthService authService;
  final PlotRepository plotRepository;

  @override
  State<SoilFormScreen> createState() => _SoilFormScreenState();
}

class _SoilFormScreenState extends State<SoilFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _phController = TextEditingController();
  final _moistureController = TextEditingController();

  Stream<List<Plot>>? _plotsStream;
  String? _selectedParcelId;

  @override
  void initState() {
    super.initState();

    final user = widget.authService.currentUser;

    if (user != null) {
      _plotsStream = widget.plotRepository.getPlots(user.uid);
    }
  }

  @override
  void dispose() {
    _phController.dispose();
    _moistureController.dispose();
    super.dispose();
  }

  double? _parseNumber(String? value) {
    if (value == null) return null;

    final normalized = value.trim().replaceAll(',', '.');

    return double.tryParse(normalized);
  }

  String? _validatePh(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Unesite pH vrijednost tla.';
    }

    final ph = _parseNumber(value);

    if (ph == null || !ph.isFinite) {
      return 'Unesite valjanu pH vrijednost.';
    }

    if (ph < 0 || ph > 14) {
      return 'pH vrijednost mora biti između 0 i 14.';
    }

    return null;
  }

  String? _validateMoisture(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Unesite vlažnost tla.';
    }

    final moisture = _parseNumber(value);

    if (moisture == null || !moisture.isFinite) {
      return 'Unesite valjanu vrijednost vlažnosti.';
    }

    if (moisture < 0 || moisture > 100) {
      return 'Vlažnost mora biti između 0 i 100 %.';
    }

    return null;
  }

  void _validateEntry() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedParcelId == null) {
      return;
    }

    final ph = _parseNumber(_phController.text)!;
    final moisture = _parseNumber(_moistureController.text)!;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Unos je ispravan: pH $ph, '
              'vlažnost $moisture %. '
              'Spremanje podataka dodajemo u ASG-90.',
        ),
      ),
    );
  }

  Widget _buildForm(List<Plot> plots) {
    final selectedId = plots.any(
          (plot) => plot.id == _selectedParcelId,
    )
        ? _selectedParcelId
        : null;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Evidencija podataka o tlu',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Odaberite parcelu i unesite izmjerene '
                'vrijednosti pH i vlažnosti tla.',
          ),

          const SizedBox(height: 24),

          DropdownButtonFormField<String>(
            initialValue: selectedId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Parcela *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.landscape_outlined),
            ),
            items: [
              for (final plot in plots)
                DropdownMenuItem<String>(
                  value: plot.id,
                  child: Text(plot.name),
                ),
            ],
            onChanged: (value) {
              setState(() {
                _selectedParcelId = value;
              });
            },
            validator: (value) {
              if (value == null) {
                return 'Odaberite parcelu.';
              }
              return null;
            },
          ),

          const SizedBox(height: 20),

          TextFormField(
            controller: _phController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration: const InputDecoration(
              labelText: 'pH vrijednost tla *',
              hintText: 'npr. 6,5',
              helperText: 'Dopušteni raspon: 0 – 14',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.science_outlined),
            ),
            validator: _validatePh,
          ),

          const SizedBox(height: 20),

          TextFormField(
            controller: _moistureController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration: const InputDecoration(
              labelText: 'Vlažnost tla (%) *',
              hintText: 'npr. 45',
              helperText: 'Dopušteni raspon: 0 – 100 %',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.water_drop_outlined),
            ),
            validator: _validateMoisture,
          ),

          const SizedBox(height: 32),

          FilledButton.icon(
            onPressed: _validateEntry,
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Provjeri unos'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plotsStream = _plotsStream;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Podaci o tlu'),
      ),
      body: plotsStream == null
          ? const Center(
        child: Text('Korisnik nije prijavljen.'),
      )
          : StreamBuilder<List<Plot>>(
        stream: plotsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Greška prilikom učitavanja parcela: '
                    '${snapshot.error}',
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final plots = snapshot.data!;

          if (plots.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Nemate dodanih parcela. '
                      'Prvo dodajte parcelu u '
                      'izborniku Moje parcele.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return _buildForm(plots);
        },
      ),
    );
  }
}
