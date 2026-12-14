import 'package:material_ui/material_ui.dart';

import 'month_calendar.dart';

/// {@template calendar_date_picker_dialog}
/// A calendar dialog widget for date selection.
///
/// Displays a monthly calendar view where users can select dates.
/// Special dates can be marked with dot indicators.
/// {@endtemplate}
class CalendarDatePickerDialog extends StatefulWidget {
  /// {@macro calendar_date_picker_dialog}
  const new({
    super.key,
    required this.initialDate,
    this.firstDate,
    this.lastDate,
    required this.markedDates,
    this.onMonthChanged,
    required this.cancelLabel,
    required this.confirmLabel,
  });

  /// Initial selected date
  final DateTime initialDate;

  /// First selectable date (null for unlimited past)
  final DateTime? firstDate;

  /// Last selectable date (null for unlimited future)
  final DateTime? lastDate;

  /// Dates that should be marked with indicators
  final Set<DateTime> markedDates;

  /// Callback when user navigates to a different month
  /// (returns the 1st day of the month)
  final void Function(DateTime month)? onMonthChanged;

  /// Label for cancel button
  final String cancelLabel;

  /// Label for confirm button
  final String confirmLabel;

  @override
  State<CalendarDatePickerDialog> createState() =>
      _CalendarDatePickerDialogState();
}

class _CalendarDatePickerDialogState extends State<CalendarDatePickerDialog> {
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
  }

  /// Select a date
  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = date;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);

    // Calculate responsive width with maximum constraint
    final maxWidth = screenSize.width * 0.9;
    final dialogWidth = maxWidth > 400 ? 400.0 : maxWidth;
    return AlertDialog(
      contentPadding: const EdgeInsets.all(24),
      content: SizedBox(
        width: dialogWidth,
        child: MonthCalendar(
          initialMonth: widget.initialDate,
          selectedDate: _selectedDate,
          firstDate: widget.firstDate,
          lastDate: widget.lastDate,
          markedDates: widget.markedDates,
          onMonthChanged: widget.onMonthChanged,
          onDateSelected: _selectDate,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_selectedDate),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
