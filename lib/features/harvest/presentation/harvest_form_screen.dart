import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../shared/formatters/date_format.dart';
import '../../../shared/models/harvest.dart';
import '../../../shared/models/planting.dart';
import '../../../shared/widgets/app_components.dart';
import '../domain/harvest_form_validator.dart';
import '../domain/harvest_repository.dart';

class HarvestFormScreen extends StatefulWidget {
  const HarvestFormScreen({
    super.key,
    required this.harvestRepository,
    required this.ownerId,
    required this.plantings,
    this.parcelAreaById = const {},
    this.plantingLabelBuilder,
    this.harvestToEdit,
  });

  final HarvestRepository harvestRepository;
  final String ownerId;
  final List<Planting> plantings;
  final Map<String, double> parcelAreaById;
  final String Function(Planting planting)? plantingLabelBuilder;
  final Harvest? harvestToEdit;

  bool get isEditing => harvestToEdit != null;

  @override
  State<HarvestFormScreen> createState() => _HarvestFormScreenState();
}

class _HarvestFormScreenState extends State<HarvestFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _quantityController;
  late final TextEditingController _noteController;

  String? _selectedPlantingId;
  late DateTime _harvestedAt;
  HarvestQuantityUnit _unit = HarvestQuantityUnit.kg;
  String? _plantingError;
  String? _dateError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final editing = widget.harvestToEdit;
    if (editing != null) {
      final hasEditingPlanting =
      widget.plantings.any((p) => p.id == editing.plantingId);
      _selectedPlantingId = hasEditingPlanting ? editing.plantingId : null;
      _harvestedAt = editing.harvestedAt.toDate();
      _unit = HarvestQuantityUnit.kg;
      _quantityController = TextEditingController(
        text: HarvestFormValidator.formatFromKilograms(
          editing.quantityKg,
          _unit,
        ),
      );
      _noteController = TextEditingController(text: editing.note);
    } else {
      _selectedPlantingId =
      widget.plantings.length == 1 ? widget.plantings.first.id : null;
      _harvestedAt = DateTime.now();
      _quantityController = TextEditingController();
      _noteController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Planting? get _selectedPlanting {
    if (_selectedPlantingId == null) return null;
    for (final planting in widget.plantings) {
      if (planting.id == _selectedPlantingId) return planting;
    }
    return null;
  }

  String _plantingLabel(Planting planting) {
    if (widget.plantingLabelBuilder != null) {
      return widget.plantingLabelBuilder!(planting);
    }
    return 'Sadnja ${planting.id} (${planting.seasonYear})';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _harvestedAt,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _harvestedAt = picked;
        _dateError = HarvestFormValidator.validateHarvestDate(_harvestedAt);
      });
    }
  }

  void _onUnitChanged(HarvestQuantityUnit newUnit) {
    if (_unit == newUnit) return;
    final currentKg = HarvestFormValidator.toKilograms(
      _quantityController.text,
      _unit,
    );
    setState(() {
      _unit = newUnit;
      if (currentKg != null) {
        _quantityController.text = HarvestFormValidator.formatFromKilograms(
          currentKg,
          newUnit,
        );
      }
    });
  }

  Future<void> _submit() async {
    final plantingError = HarvestFormValidator.validatePlanting(
      _selectedPlantingId,
    );
    final dateError = HarvestFormValidator.validateHarvestDate(_harvestedAt);
    final formValid = _formKey.currentState?.validate() ?? false;

    setState(() {
      _plantingError = plantingError;
      _dateError = dateError;
    });

    if (!formValid || plantingError != null || dateError != null) {
      return;
    }

    final quantityKg = HarvestFormValidator.toKilograms(
      _quantityController.text,
      _unit,
    );
    final planting = _selectedPlanting;
    if (quantityKg == null || planting == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Odaberite valjanu sadnju i količinu.')),
      );
      return;
    }

    final parcelId = planting.parcelId;
    final areaHa = widget.harvestToEdit?.areaHaAtHarvest ??
        widget.parcelAreaById[parcelId] ??
        0.0;
    final harvestedTimestamp = Timestamp.fromDate(
      DateTime(_harvestedAt.year, _harvestedAt.month, _harvestedAt.day),
    );
    final note = _noteController.text.trim();

    setState(() => _isSaving = true);
    try {
      if (widget.isEditing) {
        final updated = widget.harvestToEdit!.copyWith(
          parcelId: parcelId,
          plantingId: planting.id,
          harvestedAt: harvestedTimestamp,
          quantityKg: quantityKg,
          areaHaAtHarvest: areaHa,
          note: note,
        );
        await widget.harvestRepository.updateHarvest(updated);
      } else {
        final now = Timestamp.now();
        final newHarvest = Harvest(
          id: '',
          ownerId: widget.ownerId,
          parcelId: parcelId,
          plantingId: planting.id,
          harvestedAt: harvestedTimestamp,
          quantityKg: quantityKg,
          areaHaAtHarvest: areaHa,
          note: note,
          createdAt: now,
        );
        await widget.harvestRepository.addHarvest(newHarvest);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Greška pri spremanju berbe: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final validSelectedId =
    widget.plantings.any((p) => p.id == _selectedPlantingId)
        ? _selectedPlantingId
        : null;

    return Scaffold(
      appBar: AppTopBar(
        title: widget.isEditing ? 'Uredi berbu' : 'Nova berba',
      ),
      body: SingleChildScrollView(
        padding: AppSpace.page,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      key: ValueKey(
                        'planting_${widget.harvestToEdit?.id ?? 'new'}_${validSelectedId ?? 'none'}',
                      ),
                      value: validSelectedId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Sadnja',
                        errorText: _plantingError,
                        helperText: widget.plantings.isEmpty
                            ? 'Nema dostupnih sadnji.'
                            : null,
                      ),
                      items: widget.plantings
                          .map(
                            (planting) => DropdownMenuItem<String>(
                          value: planting.id,
                          child: Text(
                            _plantingLabel(planting),
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                          .toList(),
                      onChanged: (_isSaving || widget.plantings.isEmpty)
                          ? null
                          : (value) {
                        setState(() {
                          _selectedPlantingId = value;
                          _plantingError =
                              HarvestFormValidator.validatePlanting(value);
                        });
                      },
                    ),
                    const SizedBox(height: AppSpace.md),
                    InkWell(
                      onTap: _isSaving ? null : _pickDate,
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Datum berbe',
                          errorText: _dateError,
                          suffixIcon: const Icon(Icons.calendar_today),
                        ),
                        child: Text(formatShortDate(_harvestedAt)),
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _quantityController,
                            enabled: !_isSaving,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Količina (${_unit.name})',
                            ),
                            validator: (value) =>
                                HarvestFormValidator.validateQuantity(
                                  value,
                                  _unit,
                                ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.md),
                        SegmentedButton<HarvestQuantityUnit>(
                          segments: const [
                            ButtonSegment(
                              value: HarvestQuantityUnit.kg,
                              label: Text('kg'),
                            ),
                            ButtonSegment(
                              value: HarvestQuantityUnit.t,
                              label: Text('t'),
                            ),
                          ],
                          selected: {_unit},
                          onSelectionChanged: _isSaving
                              ? null
                              : (selection) => _onUnitChanged(selection.first),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.md),
                    TextFormField(
                      controller: _noteController,
                      enabled: !_isSaving,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Napomena',
                      ),
                      validator: HarvestFormValidator.validateNote,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              ElevatedButton(
                onPressed: _isSaving ? null : _submit,
                child: _isSaving
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : Text(widget.isEditing ? 'Spremi promjene' : 'Spremi berbu'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
