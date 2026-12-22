import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:haptics/haptics.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider_utils/provider_utils.dart';
import 'package:scroll_calendar/scroll_calendar.dart';

import '../../adapters/adapters.dart';

/// {@template onepage.DiaryController}
/// Moves the diary to a date.
/// {@endtemplate}
class DiaryController {
  /// {@macro onepage.DiaryController}
  const new({
    required this.scrollCalendarController,
    required this._cachedDiaries,
    required this._isLoading,
    required this._haptics,
  });

  /// The controller of the calendar of the diary.
  final ScrollCalendarController scrollCalendarController;

  final CachedDiaries _cachedDiaries;
  final IsLoading _isLoading;
  final Haptics _haptics;

  /// Jumps to the date in the calendar of the diary.
  Future<void> jumpTo(DateTime date) async {
    _isLoading.show();

    // Ensure the selected date is loaded before scrolling.
    await _cachedDiaries.loadThrough(date);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _isLoading.hide();

      // Scroll to selected date.
      await scrollCalendarController.scrollToDate(date);

      // Feedback for successful date selection.
      _haptics.successFeedback();

      await scrollCalendarController.highlightDate(date);
    });
  }
}

/// {@template onepage.DefaultDiaryController}
/// Creates the [DiaryController] that the widgets below share.
/// {@endtemplate}
class DefaultDiaryController extends HookConsumerWidget {
  /// {@macro onepage.DefaultDiaryController}
  const new({super.key, required this.child});

  /// The widget below this widget in the tree.
  final Widget child;

  /// The [DiaryController] of the closest [DefaultDiaryController].
  static DiaryController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_DiaryControllerScope>();
    assert(scope != null, 'No DefaultDiaryController found in the context.');
    return scope!.controller;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cachedDiariesNotifier = ref.watch(cachedDiariesProvider.notifier);
    final isLoadingNotifier = ref.watch(isLoadingProvider.notifier);
    final haptics = ref.watch(hapticsProvider);

    final scrollCalendarController = useMemoized(ScrollCalendarController.new);
    final controller = useMemoized(
      () => DiaryController(
        scrollCalendarController: scrollCalendarController,
        cachedDiaries: cachedDiariesNotifier,
        isLoading: isLoadingNotifier,
        haptics: haptics,
      ),
      [cachedDiariesNotifier, isLoadingNotifier, haptics],
    );

    return _DiaryControllerScope(controller: controller, child: child);
  }
}

class _DiaryControllerScope extends InheritedWidget {
  const new({required this.controller, required super.child});

  final DiaryController controller;

  @override
  bool updateShouldNotify(_DiaryControllerScope oldWidget) {
    return controller != oldWidget.controller;
  }
}
