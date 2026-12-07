import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../../../shared/formatters/date_format.dart';

class ActivityCalendarScreen extends StatefulWidget {
  const ActivityCalendarScreen({super.key});

  @override
  State<ActivityCalendarScreen> createState() => _ActivityCalendarScreenState();
}

class _ActivityCalendarScreenState extends State<ActivityCalendarScreen> {
  late final _today = DateUtils.dateOnly(DateTime.now());
  late DateTime _selectedDate = _today;

  @override
  Widget build(BuildContext context) {
    return Localizations.override(
      context: context,
      locale: const Locale('hr'),
      delegates: GlobalMaterialLocalizations.delegates,
      child: Scaffold(
        appBar: AppBar(title: const Text('Kalendar aktivnosti')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    Card(
                      child: CalendarDatePicker(
                        initialDate: _today,
                        currentDate: _today,
                        firstDate: DateTime(_today.year - 100),
                        lastDate: DateTime(_today.year + 100, 12, 31),
                        onDateChanged: (date) =>
                            setState(() => _selectedDate = date),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Odabrani datum • ${formatShortDate(_selectedDate)}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
