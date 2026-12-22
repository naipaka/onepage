import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgets/widgets.dart';

void main() {
  group('CalendarDatePickerDialog', () {
    late bool closed;
    late DateTime? result;

    setUp(() {
      closed = false;
      result = null;
    });

    Future<void> showDatePickerDialog(
      WidgetTester tester, {
      Size size = const Size(800, 1000),
      ValueChanged<DateTime>? onMonthChanged,
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showDialog<DateTime>(
                  context: context,
                  builder: (_) => CalendarDatePickerDialog(
                    initialDate: DateTime(2025, 1, 10),
                    markedDates: const {},
                    shortcuts: [
                      (label: 'Last year', date: DateTime(2024, 1, 15)),
                    ],
                    onMonthChanged: onMonthChanged,
                  ),
                );
                closed = true;
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    testWidgets('selects the initial date', (tester) async {
      await showDatePickerDialog(tester);

      final calendar = tester.widget<MonthCalendar>(find.byType(MonthCalendar));
      expect(calendar.selectedDate, DateTime(2025, 1, 10));
    });

    testWidgets('closes with the tapped date', (tester) async {
      await showDatePickerDialog(tester);
      await tester.tap(find.text('20'));
      await tester.pumpAndSettle();

      expect(closed, isTrue);
      expect(result, DateTime(2025, 1, 20));
    });

    testWidgets('closes with the date of the tapped shortcut', (tester) async {
      await showDatePickerDialog(tester);
      await tester.tap(find.text('Last year'));
      await tester.pumpAndSettle();

      expect(closed, isTrue);
      expect(result, DateTime(2024, 1, 15));
    });

    testWidgets('closes with no date when the outside is tapped', (
      tester,
    ) async {
      await showDatePickerDialog(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(closed, isTrue);
      expect(result, isNull);
    });

    testWidgets('calls back with the month moved to', (tester) async {
      final months = <DateTime>[];
      await showDatePickerDialog(tester, onMonthChanged: months.add);
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();

      expect(months, [DateTime(2025, 2)]);
    });

    testWidgets('shows days in at most 400 of width', (tester) async {
      await showDatePickerDialog(tester);

      expect(tester.getSize(find.byType(GridView)).width, 400);
    });

    testWidgets('fits in a narrow window', (tester) async {
      await showDatePickerDialog(tester, size: const Size(320, 800));

      expect(
        tester.getSize(find.byType(MonthCalendar)).width,
        lessThanOrEqualTo(288),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
