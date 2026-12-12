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
                    onMonthChanged: onMonthChanged,
                    cancelLabel: 'Cancel',
                    confirmLabel: 'OK',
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

    testWidgets('returns the initial date when no date is tapped', (
      tester,
    ) async {
      await showDatePickerDialog(tester);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(closed, isTrue);
      expect(result, DateTime(2025, 1, 10));
    });

    testWidgets('returns the tapped date', (tester) async {
      await showDatePickerDialog(tester);
      await tester.tap(find.text('20'));
      await tester.pumpAndSettle();
      expect(closed, isFalse);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(result, DateTime(2025, 1, 20));
    });

    testWidgets('returns no date when it is canceled', (tester) async {
      await showDatePickerDialog(tester);
      await tester.tap(find.text('20'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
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

    testWidgets('is at most 400 wide', (tester) async {
      await showDatePickerDialog(tester);

      expect(tester.getSize(find.byType(MonthCalendar)).width, 400);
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
