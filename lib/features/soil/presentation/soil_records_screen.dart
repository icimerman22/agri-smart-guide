
import 'package:flutter/material.dart';

import '../../auth/domain/auth_service.dart';
import '../../plots/domain/plot_repository.dart';
import '../../plots/domain/plot_model.dart';
import '../domain/soil_repository.dart';
import '../domain/soil_record.dart';
import 'soil_form_screen.dart';

class SoilRecordsScreen extends StatefulWidget {
  const SoilRecordsScreen({
    super.key,
    required this.authService,
    required this.plotRepository,
    required this.soilRepository,
  });

  final AuthService authService;
  final PlotRepository plotRepository;
  final SoilRepository soilRepository;

  @override
  State<SoilRecordsScreen> createState() =>
      _SoilRecordsScreenState();
}

class _SoilRecordsScreenState extends State<SoilRecordsScreen> {
  Stream<List<SoilRecord>>? _recordsStream;
  Stream<List<Plot>>? _plotsStream;

  @override
  void initState() {
    super.initState();

    final user = widget.authService.currentUser;

    if (user != null) {
      _recordsStream =
          widget.soilRepository.watchRecords(user.uid);

      _plotsStream =
          widget.plotRepository.watchPlots(user.uid);
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day.$month.${date.year}. $hour:$minute';
  }

  String _formatNumber(double number) {
    return number.toString().replaceAll('.', ',');
  }

  Future<void> _openForm({SoilRecord? record}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SoilFormScreen(
          authService: widget.authService,
          plotRepository: widget.plotRepository,
          soilRepository: widget.soilRepository,
          recordToEdit: record,
        ),
      ),
    );

    if (!mounted || saved != true) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          record == null
              ? 'Mjerenje tla je spremljeno.'
              : 'Mjerenje tla je ažurirano.',
        ),
      ),
    );
  }

  Widget _buildRecords(
      List<SoilRecord> records,
      Map<String, Plot> plots,
      ) {
    if (records.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.science_outlined,
                size: 64,
                color: Colors.grey,
              ),
              const SizedBox(height: 16),
              const Text(
                'Još nemate evidentiranih mjerenja tla.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add),
                label: const Text('Dodaj prvo mjerenje'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: records.length,
      itemBuilder: (context, index) {
        final record = records[index];

        final parcelName =
            plots[record.parcelId]?.name ??
                'Nepoznata parcela';

        return Card(
          margin: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          child: ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.water_drop_outlined),
            ),
            title: Text(
              parcelName,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              'pH: ${_formatNumber(record.ph)} • '
                  'Vlažnost: ${_formatNumber(record.moisturePercent)} %\n'
                  'Mjereno: ${_formatDate(record.measuredAt.toDate())}',
            ),
            isThreeLine: true,
            trailing: IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Uredi mjerenje',
              onPressed: () => _openForm(record: record),
            ),
            onTap: () => _openForm(record: record),
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    final recordsStream = _recordsStream;
    final plotsStream = _plotsStream;

    if (recordsStream == null || plotsStream == null) {
      return const Center(
        child: Text('Korisnik nije prijavljen.'),
      );
    }

    return StreamBuilder<List<Plot>>(
      stream: plotsStream,
      builder: (context, plotsSnapshot) {
        if (plotsSnapshot.hasError) {
          return Center(
            child: Text(
              'Greška prilikom učitavanja parcela: '
                  '${plotsSnapshot.error}',
            ),
          );
        }

        if (!plotsSnapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final plots = {
          for (final plot in plotsSnapshot.data!)
            plot.id: plot,
        };

        return StreamBuilder<List<SoilRecord>>(
          stream: recordsStream,
          builder: (context, recordsSnapshot) {
            if (recordsSnapshot.hasError) {
              return Center(
                child: Text(
                  'Greška prilikom učitavanja '
                      'mjerenja tla: ${recordsSnapshot.error}',
                ),
              );
            }

            if (!recordsSnapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            return _buildRecords(
              recordsSnapshot.data!,
              plots,
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Podaci o tlu'),
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        tooltip: 'Dodaj mjerenje tla',
        child: const Icon(Icons.add),
      ),
    );
  }
}
