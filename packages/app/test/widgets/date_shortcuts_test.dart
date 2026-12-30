import 'package:flutter_test/flutter_test.dart';
import 'package:i18n/i18n.dart';
import 'package:onepage/widgets/widgets.dart';

void main() {
  group('shortcuts', () {
    final t = AppLocale.en.buildSync();

    test('returns today, and a week, a month, and a year ago', () {
      expect(DateTime(2026, 1, 5, 21, 30).shortcuts(t), [
        (label: 'Today', date: DateTime(2026, 1, 5)),
        (label: '1 week ago', date: DateTime(2025, 12, 29)),
        (label: '1 month ago', date: DateTime(2025, 12, 5)),
        (label: '1 year ago', date: DateTime(2025, 1, 5)),
      ]);
    });

    test('returns the last day of a shorter month', () {
      final monthAgo = DateTime(2026, 3, 31).shortcuts(t)[2];
      expect(monthAgo.date, DateTime(2026, 2, 28));

      final yearAgo = DateTime(2028, 2, 29).shortcuts(t)[3];
      expect(yearAgo.date, DateTime(2027, 2, 28));
    });
  });
}
