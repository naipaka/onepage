import 'package:clock/clock.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgets/widgets.dart';

import '../../adapters/adapters.dart';
import '../../widgets/widgets.dart';

/// {@template onepage.CalendarPage}
/// The calendar that moves the diary beside it to the tapped date.
/// {@endtemplate}
class CalendarPage extends HookConsumerWidget {
  /// {@macro onepage.CalendarPage}
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diariesWithDates = ref.watch(cachedDiariesProvider).value;
    final cachedDiariesNotifier = ref.watch(cachedDiariesProvider.notifier);

    final today = useMemoized(clock.now);
    final selectedDate = useState<DateTime?>(null);

    final diaryController = DefaultDiaryController.of(context);

    final diaries = diariesWithDates?.diaries ?? [];

    final entries = diaries.where((diary) {
      return diary.entry.content.trim().isNotEmpty;
    });
    final entryDates = entries.map((diary) {
      return diary.entry.date;
    }).toSet();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(context.t.home.calendar),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: MonthCalendar(
            initialMonth: today,
            selectedDate: selectedDate.value,
            markedDates: entryDates,
            shortcuts: clock.now().shortcuts(context.t),
            horizontalPadding: 16,
            // Loads the month to mark its diaries.
            onMonthChanged: cachedDiariesNotifier.loadThrough,
            onDateSelected: (date) async {
              selectedDate.value = date;
              await diaryController.jumpTo(date);
            },
          ),
        ),
      ),
    );
  }
}
