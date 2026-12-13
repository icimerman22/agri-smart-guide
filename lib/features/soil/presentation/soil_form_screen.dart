import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/app_components.dart';
import 'package:flutter/material.dart';

import '../../auth/domain/auth_service.dart';
import '../../plots/domain/plot_model.dart';
import '../../plots/domain/plot_repository.dart';
import '../domain/soil_record.dart';
import '../domain/soil_repository.dart';
import '../domain/soil_validators.dart';

class SoilFormScreen extends StatefulWidget {
  const SoilFormScreen({
    super.key,
    this.parcelId,
    required this.authService,
    required this.plotRepository,
    required this.soilRepository,
    this.recordToEdit,
  });

  final String? parcelId;
  final AuthService authService;
  final PlotRepository plotRepository;
  final SoilRepository soilRepository;
  final SoilRecord? recordToEdit;

  @override
  State<SoilFormScreen> createState() => _SoilFormScreenState();
}

class _SoilFormScreenState extends State<SoilFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _phController;
  late final TextEditingController _moistureController;

  Stream<List<Plot>>? _plotsStream;
  String? _selectedParcelId;
  bool _isSaving = false;
  bool get _isEditing => widget.recordToEdit != null;

  @override
  void initState() {
    super.initState();
    final record = widget.recordToEdit;
    _selectedParcelId = record?.parcelId ?? widget.parcelId;

    _phController = TextEditingController(text: record?.ph.toString() ?? '');

    _moistureController = TextEditingController(
      text: record?.moisturePercent.toString() ?? '',
    );
    final user = widget.authService.currentUser;

    if (user != null) {
      _plotsStream = widget.plotRepository.watchPlots(user.uid);
    }
  }

  @override
  void dispose() {
    _phController.dispose();
    _moistureController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) {
      return;
    }

    final user = widget.authService.currentUser;
    final parcelId = _selectedParcelId;

    if (user == null || parcelId == null) {
      return;
    }

    final ph = SoilValidators.parseNumber(_phController.text)!;
    final moisture = SoilValidators.parseNumber(_moistureController.text)!;

    setState(() {
      _isSaving = true;
    });

    try {
      final record = widget.recordToEdit;

      if (record == null) {
        await widget.soilRepository.addRecord(
          ownerId: user.uid,
          parcelId: parcelId,
          ph: ph,
          moisturePercent: moisture,
        );
      } else {
        await widget.soilRepository.updateRecord(
          ownerId: user.uid,
          recordId: record.id,
          parcelId: parcelId,
          ph: ph,
          moisturePercent: moisture,
        );
      }

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      final message = error is SoilException
          ? error.message
          : 'Spremanje podataka o tlu nije uspjelo: $error';

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildForm(List<Plot> plots) {
    final selectedId = plots.any((plot) => plot.id == _selectedParcelId)
        ? _selectedParcelId
        : null;

    return Form(
      key: _formKey,
      child: ListView(
        padding: AppSpace.page,
        children: [
          Text(
            _isEditing ? 'Uredi podatke o tlu' : 'Novo mjerenje tla',
            style: Theme.of(context).textTheme.titleLarge,
          ),

          const SizedBox(height: AppSpace.sm),

          const Text(
            'Odaberite parcelu i unesite izmjerene '
            'vrijednosti pH i vlažnosti tla.',
          ),

          const SizedBox(height: AppSpace.xl),

          DropdownButtonFormField<String>(
            key: ValueKey(selectedId),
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
            onChanged: _isSaving
                ? null
                : (value) {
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

          const SizedBox(height: AppSpace.section),

          AppTextField(
            controller: _phController,
            enabled: !_isSaving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            labelText: 'pH vrijednost tla *',
            hintText: 'npr. 6,5',
            helperText: 'pH izmjeren u vodi, 0 – 14',
            icon: Icons.science_outlined,
            validator: SoilValidators.ph,
          ),

          const SizedBox(height: AppSpace.section),

          AppTextField(
            controller: _moistureController,
            enabled: !_isSaving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            labelText: 'Vlažnost tla (%) *',
            hintText: 'npr. 25',
            helperText: 'Volumni udio vode, 0 – 100 %',
            icon: Icons.water_drop_outlined,
            validator: SoilValidators.moisture,
          ),

          const SizedBox(height: AppSpace.xxl),

          AppButton(
            onPressed: _isSaving ? null : _save,
            loading: _isSaving,
            icon: Icons.save_outlined,
            text: _isSaving
                ? 'Spremanje...'
                : _isEditing
                ? 'Spremi promjene'
                : 'Spremi mjerenje',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plotsStream = _plotsStream;

    return Scaffold(
      appBar: const AppTopBar(title: 'Podaci o tlu'),
      body: plotsStream == null
          ? const Center(child: Text('Korisnik nije prijavljen.'))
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
                  return const AppLoading();
                }

                final plots = snapshot.data!;

                if (plots.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpace.xl),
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
