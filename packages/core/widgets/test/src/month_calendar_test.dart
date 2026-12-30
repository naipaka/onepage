import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgets/widgets.dart';

void main() {
  group('MonthCalendar', () {
    late List<DateTime> months;
    late List<DateTime> dates;

    setUp(() {
      months = [];
      dates = [];
    });

    void testCalendar(
      String description,
      Future<void> Function(WidgetTester tester) body, {
      DateTime? initialMonth,
      DateTime? selectedDate,
      DateTime? firstDate,
      DateTime? lastDate,
      Set<DateTime> markedDates = const {},
      List<DateShortcut> shortcuts = const [],
      double horizontalPadding = 0,
      bool hasOnMonthChanged = true,
    }) {
      testWidgets(
        description,
        (tester) => withClock(Clock.fixed(DateTime(2025, 1, 15)), () async {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 368,
                    child: MonthCalendar(
                      initialMonth: initialMonth ?? DateTime(2025, 1, 10),
                      selectedDate: selectedDate,
                      firstDate: firstDate,
                      lastDate: lastDate,
                      markedDates: markedDates,
                      shortcuts: shortcuts,
                      horizontalPadding: horizontalPadding,
                      onMonthChanged: hasOnMonthChanged ? months.add : null,
                      onDateSelected: dates.add,
                    ),
                  ),
                ),
              ),
            ),
          );
          await body(tester);
        }),
      );
    }

    ColorScheme colorScheme(WidgetTester tester) {
      return Theme.of(tester.element(find.byType(MonthCalendar))).colorScheme;
    }

    BoxDecoration decorationOf(WidgetTester tester, String day) {
      final box = tester.widget<DecoratedBox>(
        find
            .ancestor(of: find.text(day), matching: find.byType(DecoratedBox))
            .first,
      );
      return box.decoration as BoxDecoration;
    }

    Color? textColorOf(WidgetTester tester, String day) {
      return tester.widget<Text>(find.text(day)).style?.color;
    }

    /// The dot of a marked [day].
    Finder dotOf(String day) {
      return find.descendant(
        of: find
            .ancestor(of: find.text(day), matching: find.byType(Stack))
            .first,
        matching: find.byType(Container),
      );
    }

    Color? dotColorOf(WidgetTester tester, String day) {
      final container = tester.widget<Container>(dotOf(day));
      return (container.decoration! as BoxDecoration).color;
    }

    testCalendar('shows every day of the month under its weekday', (
      tester,
    ) async {
      expect(find.text('January 2025'), findsOneWidget);
      for (var day = 1; day <= 31; day++) {
        expect(find.text('$day'), findsOneWidget);
      }
      expect(find.text('32'), findsNothing);
      expect(
        tester.getCenter(find.text('1')).dx,
        moreOrLessEquals(tester.getCenter(find.text('Wed')).dx, epsilon: 4),
      );
      expect(
        tester.getCenter(find.text('Sun')).dx,
        lessThan(tester.getCenter(find.text('Sat')).dx),
      );
    });

    testCalendar('moves to another month with the arrows', (tester) async {
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text('February 2025'), findsOneWidget);
      expect(find.text('29'), findsNothing);

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      expect(find.text('December 2024'), findsOneWidget);

      expect(months, [
        DateTime(2025, 2),
        DateTime(2025),
        DateTime(2024, 12),
      ]);
    });

    testCalendar('moves to another month with a swipe', (tester) async {
      await tester.fling(find.text('15'), const Offset(-200, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('February 2025'), findsOneWidget);

      await tester.fling(find.text('15'), const Offset(200, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('January 2025'), findsOneWidget);

      expect(months, [DateTime(2025, 2), DateTime(2025)]);
      expect(dates, isEmpty);
    });

    testCalendar('stays on the month after a drag without speed', (
      tester,
    ) async {
      await tester.timedDrag(
        find.text('15'),
        const Offset(-100, 0),
        const Duration(seconds: 60),
      );
      await tester.pumpAndSettle();

      expect(find.text('January 2025'), findsOneWidget);
      expect(months, isEmpty);
    });

    testCalendar(
      'moves to another month without a callback',
      hasOnMonthChanged: false,
      (tester) async {
        await tester.tap(find.byIcon(Icons.chevron_right));
        await tester.pumpAndSettle();
        expect(find.text('February 2025'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.chevron_left));
        await tester.pumpAndSettle();
        expect(find.text('January 2025'), findsOneWidget);
      },
    );

    testCalendar('calls back with the tapped date', (tester) async {
      await tester.tap(find.text('20'));

      expect(dates, [DateTime(2025, 1, 20)]);
    });

    testCalendar(
      'selects only dates in the range',
      firstDate: DateTime(2025, 1, 10),
      lastDate: DateTime(2025, 1, 20),
      (tester) async {
        for (final day in ['9', '10', '20', '21']) {
          await tester.tap(find.text(day));
        }

        expect(dates, [DateTime(2025, 1, 10), DateTime(2025, 1, 20)]);
        final disabled = colorScheme(tester).onSurface.withValues(alpha: 0.38);
        expect(textColorOf(tester, '9'), disabled);
        expect(textColorOf(tester, '21'), disabled);
        expect(textColorOf(tester, '10'), colorScheme(tester).onSurface);
      },
    );

    testCalendar(
      'shows the selected date and today',
      selectedDate: DateTime(2025, 1, 10),
      (tester) async {
        final colors = colorScheme(tester);

        expect(decorationOf(tester, '10').color, colors.primary);
        expect(decorationOf(tester, '10').border, isNull);
        expect(textColorOf(tester, '10'), colors.onPrimary);

        expect(decorationOf(tester, '15').color, colors.surfaceContainer);
        expect(decorationOf(tester, '15').border, isNotNull);
        expect(textColorOf(tester, '15'), colors.primary);

        expect(decorationOf(tester, '16').color, isNull);
        expect(decorationOf(tester, '16').border, isNull);
      },
    );

    testCalendar(
      'shows today as selected when it is selected',
      selectedDate: DateTime(2025, 1, 15),
      (tester) async {
        expect(decorationOf(tester, '15').color, colorScheme(tester).primary);
        expect(decorationOf(tester, '15').border, isNull);
      },
    );

    testCalendar(
      'marks dates with dots',
      selectedDate: DateTime(2025, 1, 10),
      markedDates: {
        DateTime(2025, 1, 10, 12),
        DateTime(2025, 1, 15),
        DateTime(2025, 1, 16),
        DateTime(2025, 2, 17),
      },
      (tester) async {
        final colors = colorScheme(tester);

        expect(dotColorOf(tester, '10'), colors.onPrimary);
        expect(dotColorOf(tester, '15'), colors.primary);
        expect(dotColorOf(tester, '16'), colors.primary);
        expect(dotOf('17'), findsNothing);
      },
    );

    group('shortcuts', () {
      final shortcuts = [
        (label: 'Today', date: DateTime(2025, 1, 15)),
        (label: '1 month ago', date: DateTime(2024, 12, 15)),
      ];

      testCalendar(
        'selects the date and shows its month',
        (tester) async {
          await tester.tap(find.text('1 month ago'));
          await tester.pumpAndSettle();

          expect(find.text('December 2024'), findsOneWidget);
          expect(months, [DateTime(2024, 12)]);
          expect(dates, [DateTime(2024, 12, 15)]);
        },
        shortcuts: shortcuts,
      );

      testCalendar(
        'stays on the month of the date',
        (tester) async {
          await tester.tap(find.text('Today'));
          await tester.pumpAndSettle();

          expect(months, isEmpty);
          expect(dates, [DateTime(2025, 1, 15)]);
        },
        shortcuts: shortcuts,
      );

      testCalendar(
        'returns to the month of the date that is already selected',
        (tester) async {
          await tester.tap(find.byIcon(Icons.chevron_right));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Today'));
          await tester.pumpAndSettle();

          expect(find.text('January 2025'), findsOneWidget);
          expect(months, [DateTime(2025, 2), DateTime(2025)]);
        },
        selectedDate: DateTime(2025, 1, 15),
        shortcuts: shortcuts,
      );

      testCalendar(
        'starts the row at the padding and scrolls it to the edge',
        (tester) async {
          expect(tester.getRect(find.byType(ActionChip).first).left, 16);
          expect(tester.getRect(find.byType(GridView)).left, 16);
          expect(tester.getRect(find.byType(GridView)).right, 352);
          expect(tester.getSize(find.byType(TrailingFade)).width, 368);
        },
        shortcuts: shortcuts,
        horizontalPadding: 16,
      );
    });
  });
}
