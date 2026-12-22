import 'package:clock/clock.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'trailing_fade.dart';

/// A date that a calendar offers with a label, such as today.
typedef DateShortcut = ({String label, DateTime date});

/// {@template widgets.MonthCalendar}
/// A calendar of one month, which moves to another month with the arrows or a
/// horizontal swipe.
///
/// Dates can be marked with dots. The shortcuts above the days select a date at
/// once and show its month.
/// {@endtemplate}
class MonthCalendar extends StatefulWidget {
  /// {@macro widgets.MonthCalendar}
  const new({
    super.key,
    required this.initialMonth,
    required this.selectedDate,
    this.firstDate,
    this.lastDate,
    required this.markedDates,
    required this.shortcuts,
    this.horizontalPadding = 0,
    this.onMonthChanged,
    required this.onDateSelected,
  });

  /// A date in the month shown first.
  final DateTime initialMonth;

  /// The selected date, or null when no date is selected.
  final DateTime? selectedDate;

  /// First selectable date (null for unlimited past)
  final DateTime? firstDate;

  /// Last selectable date (null for unlimited future)
  final DateTime? lastDate;

  /// Dates that should be marked with indicators
  final Set<DateTime> markedDates;

  /// The dates to select with one tap, in a row that scrolls horizontally.
  final List<DateShortcut> shortcuts;

  /// The space on the left and the right of the calendar, which the row of
  /// [shortcuts] scrolls through.
  final double horizontalPadding;

  /// Callback when user navigates to a different month
  /// (returns the 1st day of the month)
  final void Function(DateTime month)? onMonthChanged;

  /// Called with the date that the user taps, or the date of the shortcut.
  final ValueChanged<DateTime> onDateSelected;

  @override
  State<MonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends State<MonthCalendar> {
  late DateTime _displayDate;

  @override
  void initState() {
    super.initState();
    _displayDate = DateTime(
      widget.initialMonth.year,
      widget.initialMonth.month,
    );
  }

  /// Navigate to previous month
  void _previousMonth() {
    setState(() {
      _displayDate = DateTime(_displayDate.year, _displayDate.month - 1);
    });
    // Call onMonthChanged callback with the 1st day of the new month
    widget.onMonthChanged?.call(
      DateTime(_displayDate.year, _displayDate.month),
    );
  }

  /// Navigate to next month
  void _nextMonth() {
    setState(() {
      _displayDate = DateTime(_displayDate.year, _displayDate.month + 1);
    });
    // Call onMonthChanged callback with the 1st day of the new month
    widget.onMonthChanged?.call(
      DateTime(_displayDate.year, _displayDate.month),
    );
  }

  /// Shows the month of the date of [shortcut] and selects the date
  void _selectShortcut(DateShortcut shortcut) {
    final month = DateTime(shortcut.date.year, shortcut.date.month);
    if (month != _displayDate) {
      setState(() {
        _displayDate = month;
      });
      widget.onMonthChanged?.call(month);
    }
    widget.onDateSelected(shortcut.date);
  }

  /// Get weekday labels using intl
  List<String> _getWeekdayLabels(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final dateFormat = DateFormat.E(locale.toString());

    // Generate weekday labels starting from Sunday
    final sunday = DateTime(2023); // Known Sunday
    return List.generate(7, (index) {
      final date = sunday.add(Duration(days: index));
      return dateFormat.format(date);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final padding = EdgeInsets.symmetric(horizontal: widget.horizontalPadding);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: padding,
          child: Row(
            children: [
              IconButton(
                onPressed: _previousMonth,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  DateFormat.yMMMM(
                    Localizations.localeOf(context).toString(),
                  ).format(_displayDate),
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                onPressed: _nextMonth,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: TrailingFade(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: padding,
              child: Row(
                spacing: 8,
                children: [
                  for (final shortcut in widget.shortcuts)
                    ActionChip(
                      label: Text(shortcut.label),
                      labelStyle: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      backgroundColor: colorScheme.surface,
                      side: BorderSide(
                        color: colorScheme.onSurface.withValues(alpha: 0.3),
                      ),
                      onPressed: () => _selectShortcut(shortcut),
                    ),
                ],
              ),
            ),
          ),
        ),
        // Weekday header
        Padding(
          padding: padding,
          child: Row(
            children: _getWeekdayLabels(context)
                .map(
                  (day) => Expanded(
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: padding,
          child: AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            // Use GestureDetector instead of PageView for swipe functionality
            // because PageView forces all pages to have the same height,
            // preventing dynamic height changes based on calendar content.
            child: GestureDetector(
              onHorizontalDragEnd: (details) {
                if (details.primaryVelocity! > 0) {
                  // Swipe right - previous month
                  _previousMonth();
                } else if (details.primaryVelocity! < 0) {
                  // Swipe left - next month
                  _nextMonth();
                }
              },
              child: _CalendarGrid(
                displayDate: _displayDate,
                selectedDate: widget.selectedDate,
                firstDate: widget.firstDate,
                lastDate: widget.lastDate,
                markedDates: widget.markedDates,
                onDateSelected: widget.onDateSelected,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Calendar grid widget for displaying calendar dates
class _CalendarGrid extends StatelessWidget {
  const new({
    required this.displayDate,
    required this.selectedDate,
    required this.firstDate,
    required this.lastDate,
    required this.markedDates,
    required this.onDateSelected,
  });

  final DateTime displayDate;
  final DateTime? selectedDate;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final Set<DateTime> markedDates;
  final ValueChanged<DateTime> onDateSelected;

  /// Get number of days in month
  int _getDaysInMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0).day;
  }

  /// Get weekday of first day of month (0=Sunday)
  int _getFirstDayOfWeek(DateTime date) {
    return DateTime(date.year, date.month).weekday % 7;
  }

  /// Check if date is selectable
  bool _isDateSelectable(DateTime date) {
    if (firstDate != null && date.isBefore(firstDate!)) {
      return false;
    }
    if (lastDate != null && date.isAfter(lastDate!)) {
      return false;
    }
    return true;
  }

  /// Check if date is marked
  bool _isMarked(DateTime date) {
    if (markedDates.isEmpty) {
      return false;
    }
    return markedDates.any(
      (markedDate) => DateUtils.isSameDay(markedDate, date),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final daysInMonth = _getDaysInMonth(displayDate);
    final firstDayOfWeek = _getFirstDayOfWeek(displayDate);

    // Calculate required rows dynamically
    final totalDays = daysInMonth + firstDayOfWeek;
    final requiredRows = (totalDays / 7).ceil();
    final totalCells = requiredRows * 7;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: totalCells,
      itemBuilder: (context, index) {
        final dayNumber = index - firstDayOfWeek + 1;

        if (dayNumber < 1 || dayNumber > daysInMonth) {
          return const SizedBox.shrink();
        }

        final date = DateTime(displayDate.year, displayDate.month, dayNumber);
        final isSelectable = _isDateSelectable(date);
        final isSelected = DateUtils.isSameDay(date, selectedDate);
        final isMarked = _isMarked(date);
        final isToday = DateUtils.isSameDay(date, clock.now());

        return InkWell(
          onTap: isSelectable ? () => onDateSelected(date) : null,
          borderRadius: BorderRadius.circular(16),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isSelected
                  ? colorScheme.primary
                  : isToday && !isSelected
                  ? colorScheme.surfaceContainer
                  : null,
              borderRadius: BorderRadius.circular(16),
              border: isToday && !isSelected
                  ? Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.5),
                    )
                  : null,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  dayNumber.toString(),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: !isSelectable
                        ? colorScheme.onSurface.withValues(alpha: 0.38)
                        : isSelected
                        ? colorScheme.onPrimary
                        : isToday
                        ? colorScheme.primary
                        : colorScheme.onSurface,
                    fontWeight: isSelected || isToday
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
                if (isMarked)
                  Positioned(
                    bottom: 4,
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? colorScheme.onPrimary
                            : isToday
                            ? colorScheme.primary
                            : colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
