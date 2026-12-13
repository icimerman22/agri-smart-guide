import '../../../shared/widgets/app_components.dart';
import 'package:flutter/material.dart';

class ActivityMonthCalendar extends StatefulWidget {
  const ActivityMonthCalendar({
    super.key,
    required this.today,
    required this.selectedDate,
    required this.hasTasks,
    required this.onDateSelected,
  });

  final DateTime today;
  final DateTime selectedDate;
  final bool Function(DateTime) hasTasks;
  final ValueChanged<DateTime> onDateSelected;

  @override
  State<ActivityMonthCalendar> createState() => _ActivityMonthCalendarState();
}

class _ActivityMonthCalendarState extends State<ActivityMonthCalendar> {
  static const _daysPerWeek = DateTime.daysPerWeek;
  static const _dayHeight = 42.0;
  static const _maxWeeks = 6;
  late final _firstDate = DateTime(widget.today.year - 100);
  late final _lastDate = DateTime(widget.today.year + 100, 12, 31);
  late final _lastPage = DateUtils.monthDelta(_firstDate, _lastDate);
  late int _page = DateUtils.monthDelta(_firstDate, widget.today);
  late final _controller = PageController(initialPage: _page, keepPage: false);

  DateTime _monthAt(int page) =>
      DateUtils.addMonthsToMonthDate(_firstDate, page);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _moveToPage(int page) => _controller.animateToPage(
    page,
    duration: const Duration(milliseconds: 200),
    curve: Curves.easeInOut,
  );

  Future<void> _chooseYear() async {
    final month = _monthAt(_page);
    final localizations = MaterialLocalizations.of(context);
    final date = await showDialog<DateTime>(
      context: context,
      builder: (dialogContext) => Localizations.override(
        context: context,
        child: AlertDialog(
          title: Text(localizations.selectYearSemanticsLabel),
          content: SizedBox(
            width: 320,
            height: 240,
            child: YearPicker(
              firstDate: _firstDate,
              lastDate: _lastDate,
              currentDate: widget.today,
              selectedDate: month,
              onChanged: (value) => Navigator.pop(dialogContext, value),
            ),
          ),
        ),
      ),
    );
    if (!mounted || date == null) return;
    _controller.jumpToPage(DateUtils.monthDelta(_firstDate, date));
    final lastDay = DateUtils.getDaysInMonth(date.year, date.month);
    final day = widget.selectedDate.day.clamp(1, lastDay);
    widget.onDateSelected(DateTime.utc(date.year, date.month, day));
  }

  Widget _buildMonth(DateTime month, MaterialLocalizations localizations) {
    final offset = DateUtils.firstDayOffset(
      month.year,
      month.month,
      localizations,
    );
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    return GridView.builder(
      padding: EdgeInsets.zero,
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _daysPerWeek,
        mainAxisExtent: _dayHeight,
      ),
      itemCount: offset + days,
      itemBuilder: (context, index) {
        if (index < offset) return const SizedBox.shrink();
        final date = DateTime.utc(month.year, month.month, index - offset + 1);
        return _CalendarDay(
          date: date,
          isSelected: date == widget.selectedDate,
          isToday: date == widget.today,
          hasTasks: widget.hasTasks(date),
          onTap: () => widget.onDateSelected(date),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final firstWeekday = localizations.firstDayOfWeekIndex;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.sm,
        AppSpace.xs,
        AppSpace.sm,
        AppSpace.sm,
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                tooltip: localizations.previousMonthTooltip,
                onPressed: _page == 0 ? null : () => _moveToPage(_page - 1),
              ),
              Expanded(
                child: TextButton(
                  onPressed: _chooseYear,
                  child: Text(
                    localizations.formatMonthYear(_monthAt(_page)),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                tooltip: localizations.nextMonthTooltip,
                onPressed: _page == _lastPage
                    ? null
                    : () => _moveToPage(_page + 1),
              ),
            ],
          ),
          Row(
            children: [
              for (var index = 0; index < _daysPerWeek; index++)
                Expanded(
                  child: Text(
                    localizations.narrowWeekdays[(firstWeekday + index) %
                        _daysPerWeek],
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          SizedBox(
            height: _dayHeight * _maxWeeks,
            child: PageView.builder(
              controller: _controller,
              itemCount: _lastPage + 1,
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder: (context, page) =>
                  _buildMonth(_monthAt(page), localizations),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarDay extends StatelessWidget {
  const _CalendarDay({
    required this.date,
    required this.isSelected,
    required this.isToday,
    required this.hasTasks,
    required this.onTap,
  });

  final DateTime date;
  final bool isSelected;
  final bool isToday;
  final bool hasTasks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final day = localizations.formatDecimal(date.day);
    final foreground = isSelected ? colors.onPrimary : colors.onSurface;
    final marker = isSelected ? colors.onPrimary : colors.primary;
    return Semantics(
      button: true,
      selected: isSelected,
      label: [
        '$day, ${localizations.formatFullDate(date)}',
        if (isToday) localizations.currentDateLabel,
        if (hasTasks) 'Ima planiranih aktivnosti',
      ].join(', '),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Center(
          child: Ink(
            width: 38,
            height: 38,
            decoration: ShapeDecoration(
              color: isSelected ? colors.primary : null,
              shape: CircleBorder(
                side: isToday ? BorderSide(color: marker) : BorderSide.none,
              ),
            ),
            child: ExcludeSemantics(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        day,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: foreground,
                        ),
                      ),
                    ),
                  ),
                  if (hasTasks)
                    Positioned(
                      bottom: 3,
                      child: SizedBox.square(
                        dimension: 5,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: marker,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
