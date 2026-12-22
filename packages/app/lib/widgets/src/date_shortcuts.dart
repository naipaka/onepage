import 'dart:math';

import 'package:i18n/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgets/widgets.dart';

/// The shortcuts of the calendar of the diary.
extension DateShortcuts on DateTime {
  /// The shortcuts to this date, and to one week, one month, and one year
  /// before it.
  List<DateShortcut> shortcuts(Translations t) {
    final labels = t.home.dateShortcuts;
    return [
      (label: labels.today, date: DateTime(year, month, day)),
      (label: labels.weekAgo, date: DateTime(year, month, day - 7)),
      (label: labels.monthAgo, date: _monthsAgo(1)),
      (label: labels.yearAgo, date: _monthsAgo(12)),
    ];
  }

  /// The same day [months] months before, or the last day of that month when
  /// it is shorter.
  DateTime _monthsAgo(int months) {
    final target = DateTime(year, month - months);
    final lastDay = DateUtils.getDaysInMonth(target.year, target.month);
    return DateTime(target.year, target.month, min(day, lastDay));
  }
}
