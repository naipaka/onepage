import 'package:material_ui/material_ui.dart';

import 'month_calendar.dart';

/// {@template calendar_date_picker_dialog}
/// A calendar dialog widget for date selection.
///
/// Displays a monthly calendar view. Tapping a date or a shortcut closes the
/// dialog with the date.
/// Special dates can be marked with dot indicators.
/// {@endtemplate}
class CalendarDatePickerDialog extends StatelessWidget {
  /// {@macro calendar_date_picker_dialog}
  const new({
    super.key,
    required this.initialDate,
    this.firstDate,
    this.lastDate,
    required this.markedDates,
    required this.shortcuts,
    this.onMonthChanged,
  });

  /// Initial selected date
  final DateTime initialDate;

  /// First selectable date (null for unlimited past)
  final DateTime? firstDate;

  /// Last selectable date (null for unlimited future)
  final DateTime? lastDate;

  /// Dates that should be marked with indicators
  final Set<DateTime> markedDates;

  /// The dates to select with one tap.
  final List<DateShortcut> shortcuts;

  /// Callback when user navigates to a different month
  /// (returns the 1st day of the month)
  final void Function(DateTime month)? onMonthChanged;

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);

    // Calculate responsive width with maximum constraint
    final maxWidth = screenSize.width * 0.9;
    final calendarWidth = maxWidth > 400 ? 400.0 : maxWidth;
    const horizontalPadding = 16.0;
    return AlertDialog(
      contentPadding: const EdgeInsets.only(top: 20, bottom: 16),
      content: SizedBox(
        width: calendarWidth + horizontalPadding * 2,
        child: MonthCalendar(
          initialMonth: initialDate,
          selectedDate: initialDate,
          firstDate: firstDate,
          lastDate: lastDate,
          markedDates: markedDates,
          shortcuts: shortcuts,
          horizontalPadding: horizontalPadding,
          onMonthChanged: onMonthChanged,
          onDateSelected: (date) => Navigator.of(context).pop(date),
        ),
      ),
    );
  }
}
