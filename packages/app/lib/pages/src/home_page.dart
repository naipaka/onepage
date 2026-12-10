import 'dart:async';

import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:db_client/db_client.dart';
import 'package:diary/diary.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_client/photo_client.dart';
import 'package:provider_utils/provider_utils.dart';
import 'package:scroll_calendar/scroll_calendar.dart';
import 'package:theme/theme.dart';
import 'package:widgets/widgets.dart';

import '../../adapters/adapters.dart';
import '../../app_asset.dart';
import '../../keys.dart';
import '../../router/src/app_page.dart';
import '../../router/src/app_routes.dart';
import '../../router/src/use_location.dart';
import '../../widgets/widgets.dart';

/// {@template onepage.HomePage}
/// Home page when the app is opened.
/// {@endtemplate}
class HomePage extends HookConsumerWidget {
  /// {@macro onepage.HomePage}
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final haptics = ref.watch(hapticsProvider);
    final inAppReviewer = ref.watch(inAppReviewerProvider);
    final cachedDiariesNotifier = ref.watch(cachedDiariesProvider.notifier);
    final isLoadingNotifier = ref.watch(isLoadingProvider.notifier);

    // Get the list of dates for the previous month for calendar display.
    final now = useMemoized(() => clock.now());
    // Get the visible date for the calendar.
    final visibleDateState = useMemoized(() => ValueNotifier(now));

    // Create a controller to manage the scroll position of the calendar.
    final scrollCalendarController = useMemoized(ScrollCalendarController.new);

    final layout = TwoPaneScope.of(context);
    final colorScheme = context.colorScheme;

    // Jump to a specified date in the calendar.
    Future<void> jumpToSpecifiedDate(DateTime? date) async {
      if (date == null || !context.mounted) {
        return;
      }

      isLoadingNotifier.show();

      // Ensure the selected date is loaded before scrolling.
      await cachedDiariesNotifier.loadThrough(date);

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        isLoadingNotifier.hide();

        // Scroll to selected date.
        await scrollCalendarController.scrollToDate(date);

        // Feedback for successful date selection.
        haptics.successFeedback();

        await scrollCalendarController.highlightDate(date);
      });
    }

    Future<void> checkInAppReview() async {
      await switch (inAppReviewer) {
        AsyncData(:final value) => value.checkAndShowReviewIfEligible(),
        _ => Future<void>.value(),
      };
    }

    Future<void> searchDiary() async {
      final selectedDate = await _SearchDiaryDialog.show(context);
      if (!context.mounted || selectedDate == null) {
        return;
      }
      await jumpToSpecifiedDate(selectedDate);
    }

    return Material(
      color: colorScheme.surface,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (layout != null) ...[
            SizedBox(
              width: layout.railEnd,
              child: NavigationPaneRail(onSearchTap: searchDiary),
            ),
            SizedBox(
              width: layout.paneEnd - layout.railEnd,
              child: _CalendarPane(onDateSelected: jumpToSpecifiedDate),
            ),
            SizedBox(width: layout.detailStart - layout.paneEnd),
          ],
          Expanded(
            key: K.homePage,
            child: MediaQuery.removePadding(
              context: context,
              removeLeft: layout != null,
              child: Scaffold(
                appBar: AppBar(
                  title: ValueListenableBuilder(
                    valueListenable: visibleDateState,
                    builder: (context, value, child) {
                      return Text(value.yMMMM(context.locale.languageCode));
                    },
                  ),
                  automaticallyImplyLeading: layout == null,
                  actions: [
                    if (layout == null) ...[
                      HapticIconButton(
                        onPressed: searchDiary,
                        icon: const Icon(Icons.search),
                      ),
                      HapticIconButton(
                        key: K.diaryDatePickerButton,
                        onPressed: () async {
                          final selectedDate =
                              await _DiaryEntryDatePickerDialog.show(
                                context,
                                initialDate: visibleDateState.value,
                              );
                          if (!context.mounted || selectedDate == null) {
                            return;
                          }
                          await jumpToSpecifiedDate(selectedDate);
                        },
                        icon: const Icon(Icons.calendar_month_outlined),
                      ),
                    ],
                  ],
                ),
                drawer: layout == null ? const _Drawer() : null,
                body: KeyboardToolbar(
                  actions: (scope) {
                    return [
                      // Undo/Redo buttons for text editing.
                      TextHistoryActionButton.undo(scope: scope),
                      TextHistoryActionButton.redo(scope: scope),
                      // Image selection button
                      _ImageSelectionActionButton(scope: scope),
                    ];
                  },
                  onDismiss: checkInAppReview,
                  child: SafeArea(
                    bottom: false,
                    child: _DiaryList(
                      controller: scrollCalendarController,
                      onVisibleDateChanged: (date) {
                        visibleDateState.value = date;
                      },
                      // About 43 Japanese characters in a line.
                      maxWidth: layout == null ? double.infinity : 720,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The diaries of the dates in a scrollable list.
class _DiaryList extends ConsumerWidget {
  const new({
    required this.controller,
    required this.onVisibleDateChanged,
    required this.maxWidth,
  });

  final ScrollCalendarController controller;
  final ValueChanged<DateTime> onVisibleDateChanged;

  /// The largest width of a diary.
  final double maxWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cachedDiaries = ref.watch(cachedDiariesProvider);
    final cachedDiariesNotifier = ref.watch(cachedDiariesProvider.notifier);

    final colorScheme = context.colorScheme;

    return cachedDiaries.when(
      loading: () => centerLoadingIndicator,
      error: (_, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error, color: colorScheme.error),
            const Gap(8),
            BodyLargeText(
              context.t.home.loadFailed,
              textAlign: TextAlign.center,
            ),
            const Gap(16),
            HapticFilledButton(
              onPressed: cachedDiariesNotifier.retry,
              child: Text(context.t.home.retry),
            ),
          ],
        ),
      ),
      data: (diariesWithDates) {
        final diaries = diariesWithDates.diaries;
        final dates = diariesWithDates.dates;
        // Wrapped with [TextFieldTapRegion] to prevent keyboard
        // hiding when tapping text fields during scroll.
        // By wrapping with [TextFieldTapRegion],
        // the TextField's onTapOutside event will not fire.
        return TextFieldTapRegion(
          child: VerticalScrollCalendar(
            key: K.diaryCalendar,
            controller: controller,
            dates: dates,
            loadMoreOlder: cachedDiariesNotifier.loadMoreOlder,
            loadMoreNewer: cachedDiariesNotifier.loadMoreNewer,
            onVisibleDateChanged: onVisibleDateChanged,
            loadingIndicator: centerLoadingIndicator,
            maxContentWidth: maxWidth,
            separatorBuilder: (_, date) {
              if (date.day != 1) {
                return const Gap(32);
              }
              return const Padding(
                padding: EdgeInsets.all(32),
                child: DashedDivider(
                  dashedHeight: 2,
                  dashedWidth: 2,
                  dashedSpace: 16,
                ),
              );
            },
            dateItemBuilder: (_, date) {
              final diary = diaries.firstWhereOrNull(
                (e) => DateUtils.isSameDay(e.entry.date, date),
              );

              return _DiaryItem(
                scrollCalendarController: controller,
                date: date,
                diary: diary,
              );
            },
          ),
        );
      },
    );
  }
}

extension on DiariesWithDates {
  /// The dates of the diaries with a text.
  Set<DateTime> get writtenDates {
    return {
      for (final diary in this.diaries)
        if (diary.entry.content.trim().isNotEmpty) diary.entry.date,
    };
  }
}

/// The calendar in the pane of a divided window.
class _CalendarPane extends HookConsumerWidget {
  const new({required this.onDateSelected});

  final ValueChanged<DateTime> onDateSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diariesWithDates = ref.watch(cachedDiariesProvider).value;
    final cachedDiariesNotifier = ref.watch(cachedDiariesProvider.notifier);

    final today = useMemoized(clock.now);
    final selectedDate = useState<DateTime?>(null);
    final location = useLocation();

    return Offstage(
      offstage: location != const HomeRouteData().location,
      child: PaneContent(
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text(context.t.home.calendar),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MonthCalendar(
                initialMonth: today,
                selectedDate: selectedDate.value,
                markedDates: diariesWithDates?.writtenDates ?? {},
                // Loads the month to mark its diaries.
                onMonthChanged: cachedDiariesNotifier.loadThrough,
                onDateSelected: (date) {
                  selectedDate.value = date;
                  onDateSelected(date);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Provides diary context (date) to descendant widgets.
///
/// This is used to identify the current diary entry from widgets
/// that need it, such as [_ImageSelectionActionButton].
class _DiaryContext extends InheritedWidget {
  const new({required this.date, required super.child});

  /// The date of this diary entry.
  final DateTime date;

  /// Retrieves the nearest [_DiaryContext] from the widget tree.
  ///
  /// Returns null if no [_DiaryContext] is found.
  static _DiaryContext? of(BuildContext context) {
    return context.getInheritedWidgetOfExactType<_DiaryContext>();
  }

  @override
  bool updateShouldNotify(_DiaryContext oldWidget) {
    return date != oldWidget.date;
  }
}

class _DiaryItem extends ConsumerWidget {
  const new({
    required this.scrollCalendarController,
    required this.date,
    required this.diary,
  });

  final ScrollCalendarController scrollCalendarController;
  final DateTime date;
  final Diary? diary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final haptics = ref.watch(hapticsProvider);
    final tracker = ref.watch(trackerProvider);
    final cachedDiariesNotifier = ref.watch(cachedDiariesProvider.notifier);
    final photoStorage = ref.watch(photoStorageProvider);
    final isRecoveringPhotos = ref.watch(
      photoRecoveryProvider.select((status) => status != null),
    );

    final t = context.t;

    final entry = diary?.entry;
    final images = diary?.images ?? [];

    Future<void> deleteImage() async {
      final image = images.firstOrNull;
      if (image == null) {
        return;
      }

      final result = await showOkCancelAlertDialog(
        context: context,
        title: t.home.deleteImage.title,
        message: t.home.deleteImage.message,
      );

      if (!context.mounted || result != OkCancelResult.ok) {
        return;
      }

      try {
        Navigator.pop(context);
        await cachedDiariesNotifier.deleteImage(imageId: image.id);
      } on Object catch (e) {
        unawaited(tracker.recordError(e, StackTrace.current));
      }
    }

    Future<void> showPhotoNotice() async {
      await showOkAlertDialog(
        context: context,
        title: t.home.photoSelector.notice.title,
        message: t.home.photoSelector.notice.message,
        okLabel: t.home.photoSelector.notice.confirm,
      );
    }

    return _DiaryContext(
      date: date,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: DiaryTextField(
              key: K.diaryTextField(date),
              content: entry?.content,
              onChanged: (_) {
                haptics.textInputFeedback();
              },
              onFocusChanged: (hasFocus) async {
                if (hasFocus) {
                  await scrollCalendarController.scrollToDate(date);
                }
              },
              save: (content) async {
                try {
                  if (entry == null) {
                    await cachedDiariesNotifier.addDiary(
                      date: date,
                      content: content,
                    );
                  } else {
                    await cachedDiariesNotifier.updateDiary(
                      id: entry.id,
                      content: content,
                    );
                  }
                } on Object catch (e) {
                  unawaited(
                    tracker.recordError(e, StackTrace.current),
                  );
                  if (!context.mounted) {
                    return;
                  }
                  showErrorToast(
                    context,
                    title: t.home.errorSavingDiary,
                    description: t.home.errorSavingDiarySolution,
                  );
                }
              },
            ),
          ),
          if (images.firstOrNull case final image?) ...[
            const Gap(8),
            PhotoThumbnail(
              key: K.diaryPhoto(date),
              file: switch (image.fileName) {
                final fileName? => photoStorage.file(fileName),
                null => null,
              },
              width: 64,
              height: 64,
              onDeleted: deleteImage,
              onInfoShown: showPhotoNotice,
              onMissingTap: () {
                PhotoRecoveryRouteData(imageId: image.id).go(context);
              },
              loading: isRecoveringPhotos,
            ),
          ],
        ],
      ),
    );
  }
}

class _PhotoRecoveryTile extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final images = ref.watch(externalDiaryImagesProvider).value;
    if (images == null || images.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: HapticNavigationListTile(
        leading: const Icon(Icons.photo_library_outlined),
        title: Text(context.t.photoRecovery.title),
        onTap: () {
          const PhotoRecoveryRouteData().go(context);
        },
      ),
    );
  }
}

class _Drawer extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Drawer(
      child: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Image.asset(AppAsset.icon.path, width: 64, height: 64),
                const Gap(4),
                HeadlineSmallText(
                  t.title,
                  color: context.colorScheme.onSurface,
                ),
              ],
            ),
          ),
          const Gap(8),
          const DashedDivider(dashedHeight: 2, dashedWidth: 2, dashedSpace: 16),
          const Gap(8),
          HapticNavigationListTile(
            leading: const Icon(Icons.home_outlined),
            title: Text(t.home.title),
            onTap: () {
              final currentRoute = GoRouterState.of(context).path;
              if (currentRoute == HomeRouteData.path) {
                Scaffold.of(context).closeDrawer();
                return;
              }
              const HomeRouteData().go(context);
            },
          ),
          const Gap(8),
          HapticNavigationListTile(
            key: K.notificationsMenuItem,
            leading: const Icon(Icons.notifications_outlined),
            title: Text(t.home.notifications),
            onTap: () {
              const NotificationsRouteData().go(context);
            },
          ),
          const Gap(8),
          HapticNavigationListTile(
            leading: const Icon(Icons.backup_outlined),
            title: Text(t.home.backup),
            onTap: () {
              const BackupRouteData().go(context);
            },
          ),
          const _PhotoRecoveryTile(),
          const Gap(8),
          HapticNavigationListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: Text(t.home.export),
            onTap: () {
              const ExportRouteData().go(context);
            },
          ),
          const Gap(8),
          HapticNavigationListTile(
            leading: const Icon(Icons.settings_outlined),
            title: Text(t.home.settings),
            onTap: () {
              const SettingsRouteData().go(context);
            },
          ),
          const Gap(8),
          HapticNavigationListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(t.home.license),
            onTap: () {
              const LicenseRouteData().go(context);
            },
          ),
        ],
      ),
    );
  }
}

class _DiaryEntryDatePickerDialog extends ConsumerWidget {
  const new({required this.initialDate});

  final DateTime initialDate;

  /// Shows a dialog to select a date for a diary entry.
  static Future<DateTime?> show(
    BuildContext context, {
    required DateTime initialDate,
  }) {
    return showDialog<DateTime>(
      context: context,
      builder: (context) {
        return _DiaryEntryDatePickerDialog(initialDate: initialDate);
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diariesWithDates = ref.watch(cachedDiariesProvider).value;
    final cachedDiariesNotifier = ref.watch(cachedDiariesProvider.notifier);

    return CalendarDatePickerDialog(
      initialDate: initialDate,
      markedDates: diariesWithDates?.writtenDates ?? {},
      // Loads the month to mark its diaries.
      onMonthChanged: cachedDiariesNotifier.loadThrough,
      cancelLabel: t.home.datePickerCancel,
      confirmLabel: t.home.datePickerConfirm,
    );
  }
}

/// Search dialog for diary entries.
class _SearchDiaryDialog extends HookConsumerWidget {
  /// Creates a search dialog.
  const new();

  /// Shows a search dialog for diary entries and returns the selected date.
  static Future<DateTime?> show(BuildContext context) async {
    return showDialog<DateTime?>(
      context: context,
      builder: (context) => const _SearchDiaryDialog(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diarySearchTerm = ref.watch(diarySearchTermProvider);
    final diarySearchTermNotifier = ref.watch(
      diarySearchTermProvider.notifier,
    );

    final searchController = useTextEditingController(text: diarySearchTerm);
    final hasText = useListenableSelector(
      searchController,
      () => searchController.text.trim().isNotEmpty,
    );
    final searchFocusNode = useFocusNode();

    useEffect(() {
      searchFocusNode.requestFocus();
      return null;
    }, []);

    void searchRecentTerm(String term) {
      searchController.value = TextEditingValue(
        text: term,
        selection: TextSelection.collapsed(offset: term.length),
      );
      diarySearchTermNotifier.set(term);
    }

    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SearchBar(
              controller: searchController,
              focusNode: searchFocusNode,
              onChanged: diarySearchTermNotifier.set,
            ),
            const Gap(16),
            Flexible(
              child: switch (hasText) {
                true => const _SearchResultsView(),
                false => _RecentSearchTermsView(onSelected: searchRecentTerm),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends HookConsumerWidget {
  const new({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final void Function(String) onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSearching = ref.watch(
      diarySearchProvider.select((search) => search.isLoading),
    );
    final hasText = useListenableSelector(
      controller,
      () => controller.text.isNotEmpty,
    );

    final colorScheme = context.colorScheme;

    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: colorScheme.onSurface.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const SizedBox(width: 8),
          Icon(
            Icons.search,
            color: colorScheme.onSurface.withValues(alpha: 0.6),
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              decoration: InputDecoration(
                hintText: context.t.search.searchHint,
                hintStyle: TextStyle(
                  color: colorScheme.onSurface.withValues(alpha: 0.6),
                  fontSize: 17,
                  fontWeight: FontWeight.w400,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              textInputAction: TextInputAction.search,
              onChanged: onChanged,
            ),
          ),
          if (isSearching) ...[
            const SizedBox(width: 8),
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(width: 8),
          ] else if (hasText) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                controller.clear();
                onChanged('');
              },
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: colorScheme.onSurface.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.clear, color: colorScheme.surface, size: 14),
              ),
            ),
            const SizedBox(width: 8),
          ] else
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _SearchResultsView extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diarySearch = ref.watch(diarySearchProvider);

    // While a new term is searched for, the value is the result of the
    // previous term.
    return switch (diarySearch.value) {
      _ when diarySearch is AsyncError => const Padding(
        padding: EdgeInsets.all(16),
        child: _SearchFailedView(),
      ),
      null || SearchResult(searchTerm: '') => const _SearchPlaceholder(),
      SearchResult(diaries: []) => const Padding(
        padding: EdgeInsets.all(16),
        child: _NoSearchResultsView(),
      ),
      final result => _SearchResultListView(
        // A new term shows its results from the top.
        key: ValueKey(result.searchTerm),
        result: result,
      ),
    };
  }
}

class _SearchPlaceholder extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.search,
          size: 64,
          color: context.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
        ),
        const SizedBox(height: 16),
        BodyLargeText(
          context.t.search.placeholder,
          color: context.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
        ),
      ],
    );
  }
}

class _RecentSearchTermsView extends ConsumerWidget {
  const new({required this.onSelected});

  final void Function(String term) onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentDiarySearchTerms = ref.watch(recentDiarySearchTermsProvider);
    final recentDiarySearchTermsNotifier = ref.watch(
      recentDiarySearchTermsProvider.notifier,
    );

    final t = context.t.search;
    final colorScheme = context.colorScheme;

    if (recentDiarySearchTerms.isEmpty) {
      return const _SearchPlaceholder();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TitleSmallText(
                t.recentTitle,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            HapticTextButton(
              onPressed: recentDiarySearchTermsNotifier.clear,
              child: Text(t.clearRecent),
            ),
          ],
        ),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final term in recentDiarySearchTerms)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.history,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    title: BodyLargeText(term, maxLines: 1),
                    trailing: IconButton(
                      tooltip: t.removeRecent,
                      onPressed: () =>
                          recentDiarySearchTermsNotifier.remove(term),
                      icon: Icon(
                        Icons.close,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    onTap: () => onSelected(term),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _NoSearchResultsView extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return BodyLargeText(
      context.t.search.noResults,
      color: context.colorScheme.onSurfaceVariant,
    );
  }
}

class _SearchFailedView extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diarySearchNotifier = ref.watch(diarySearchProvider.notifier);

    final t = context.t.search;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        BodyLargeText(
          t.failed,
          color: context.colorScheme.onSurfaceVariant,
          textAlign: TextAlign.center,
        ),
        const Gap(16),
        HapticTextButton(
          onPressed: diarySearchNotifier.retry,
          child: Text(t.retry),
        ),
      ],
    );
  }
}

class _SearchResultListView extends HookConsumerWidget {
  const new({required this.result, super.key});

  final SearchResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracker = ref.watch(trackerProvider);
    final diarySearchNotifier = ref.watch(diarySearchProvider.notifier);
    final recentDiarySearchTermsNotifier = ref.watch(
      recentDiarySearchTermsProvider.notifier,
    );
    final loadMoreFailed = useState(false);

    Future<void> loadMore() async {
      loadMoreFailed.value = false;
      try {
        await diarySearchNotifier.loadMore();
      } on Object catch (e, stackTrace) {
        unawaited(tracker.recordError(e, stackTrace));
        if (context.mounted) {
          loadMoreFailed.value = true;
        }
      }
    }

    return ScrollEndReachedListener(
      onEndReached: result.hasMore && !loadMoreFailed.value ? loadMore : null,
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: result.diaries.length + (result.hasMore ? 1 : 0),
        separatorBuilder: (context, index) => const Gap(8),
        itemBuilder: (context, index) {
          if (index == result.diaries.length) {
            return switch (loadMoreFailed.value) {
              true => _LoadMoreFailedItem(onRetry: loadMore),
              false => const _LoadingMoreItem(),
            };
          }

          final diary = result.diaries[index];
          return _SearchResultTile(
            diary: diary,
            searchTerm: result.searchTerm,
            onTap: () async {
              await recentDiarySearchTermsNotifier.add(result.searchTerm);
              if (context.mounted) {
                Navigator.of(context).pop(diary.date);
              }
            },
          );
        },
      ),
    );
  }
}

class _LoadMoreFailedItem extends StatelessWidget {
  const new({required this.onRetry});

  final void Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t.search;
    return Column(
      children: [
        BodyMediumText(
          t.loadMoreFailed,
          color: context.colorScheme.onSurfaceVariant,
          textAlign: TextAlign.center,
        ),
        const Gap(8),
        HapticTextButton(onPressed: onRetry, child: Text(t.retry)),
      ],
    );
  }
}

class _LoadingMoreItem extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: context.colorScheme.primary,
      ),
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  const new({
    required this.diary,
    required this.searchTerm,
    required this.onTap,
  });

  final DiaryEntry diary;
  final String searchTerm;
  final void Function() onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.2)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LabelMediumText(
                DateFormat.yMd(context.locale.languageCode).format(diary.date),
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              _HighlightedText(text: diary.content, searchTerm: searchTerm),
            ],
          ),
        ),
      ),
    );
  }
}

class _HighlightedText extends StatelessWidget {
  const new({required this.text, required this.searchTerm});

  final String text;
  final String searchTerm;

  @override
  Widget build(BuildContext context) {
    if (searchTerm.isEmpty) {
      return BodyMediumText(text);
    }

    final colorScheme = context.colorScheme;
    // Replace newlines with spaces to make search targets more visible.
    final normalizedText = text
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    final lowerText = normalizedText.toLowerCase();
    final lowerSearchTerm = searchTerm.toLowerCase();

    // Find the first occurrence position of the search term.
    final searchIndex = lowerText.indexOf(lowerSearchTerm);
    if (searchIndex == -1) {
      return BodyMediumText(normalizedText);
    }

    // Extract display text.
    // Total 60 characters regardless of search word length.
    const totalDisplayLength = 60;
    const halfLength = totalDisplayLength ~/ 2;
    // Simple calculation to ensure the search term is centered.
    final startIndex = (searchIndex - halfLength).clamp(
      0,
      normalizedText.length,
    );
    final endIndex = (startIndex + totalDisplayLength).clamp(
      0,
      normalizedText.length,
    );
    final displayText = normalizedText.substring(startIndex, endIndex);

    // Add ellipsis.
    final prefix = startIndex > 0 ? '...' : '';
    final suffix = endIndex < normalizedText.length ? '...' : '';

    // Create spans for highlighting.
    final spans = <TextSpan>[];

    // Add prefix.
    if (prefix.isNotEmpty) {
      spans.add(TextSpan(text: prefix));
    }

    // Search and highlight all matches within displayText.
    final lowerDisplayText = displayText.toLowerCase();
    var currentIndex = 0;

    var matchIndex = lowerDisplayText.indexOf(lowerSearchTerm);
    while (matchIndex != -1) {
      // Text before match.
      if (matchIndex > currentIndex) {
        spans.add(
          TextSpan(text: displayText.substring(currentIndex, matchIndex)),
        );
      }

      // Highlighted text.
      final actualMatch = displayText.substring(
        matchIndex,
        matchIndex + lowerSearchTerm.length,
      );
      spans.add(
        TextSpan(
          text: actualMatch,
          style: TextStyle(
            backgroundColor: colorScheme.primaryContainer,
            color: colorScheme.onPrimaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

      currentIndex = matchIndex + lowerSearchTerm.length;
      matchIndex = lowerDisplayText.indexOf(lowerSearchTerm, currentIndex);
    }

    // Remaining text.
    if (currentIndex < displayText.length) {
      spans.add(TextSpan(text: displayText.substring(currentIndex)));
    }

    // Add suffix.
    if (suffix.isNotEmpty) {
      spans.add(TextSpan(text: suffix));
    }

    return RichText(
      text: TextSpan(
        children: spans,
        style: context.textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
    );
  }
}

/// A button widget that opens the system photo picker.
///
/// When an image is picked, it stores the photo for the currently focused
/// diary entry.
class _ImageSelectionActionButton extends ConsumerWidget {
  const new({required this.scope});

  /// The focus scope node to monitor for the currently focused diary entry.
  final FocusScopeNode scope;

  /// Gets the currently focused diary context.
  _DiaryContext? get _currentDiaryContext {
    if (!scope.hasFocus) {
      return null;
    }
    final focusedContext = scope.focusedChild?.context;
    if (focusedContext == null) {
      return null;
    }
    return _DiaryContext.of(focusedContext);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cachedDiaries = ref.watch(cachedDiariesProvider);
    final cachedDiariesNotifier = ref.watch(cachedDiariesProvider.notifier);
    final tracker = ref.watch(trackerProvider);
    final prefsClient = ref.watch(prefsClientProvider);

    final t = context.t.home.photoSelector;

    return ListenableBuilder(
      listenable: FocusManager.instance,
      builder: (context, child) {
        final diaryContext = _currentDiaryContext;
        if (diaryContext == null) {
          return const IconButton(
            key: K.addPhotoButton,
            onPressed: null,
            icon: Icon(Icons.add_photo_alternate_outlined),
          );
        }

        final diaries = cachedDiaries.value?.diaries ?? [];
        final diary = diaries.firstWhereOrNull((d) {
          return DateUtils.isSameDay(d.entry.date, diaryContext.date);
        });
        final images = diary?.images ?? [];

        final hasImage = images.isNotEmpty;
        if (hasImage) {
          return const IconButton(
            key: K.addPhotoButton,
            onPressed: null,
            icon: Icon(Icons.add_photo_alternate_outlined),
          );
        }

        Future<void> selectImage() async {
          // The system picker does not hand focus back to the diary field.
          // On iOS 27 the picker takes the first responder, which closes the
          // field's input while UIKit shows the keyboard again when the
          // picker closes, so the keyboard stays without the toolbar. On
          // Android the keyboard closes and nothing shows it again. Closing
          // the input before the picker and focusing the field after it
          // brings back the keyboard and the toolbar together.
          final focusedField = scope.focusedChild;
          focusedField?.unfocus();

          // A canceled Android picker returns while the app is still
          // inactive, and Android ignores a request to show the keyboard
          // until the app's window has focus again.
          Future<void> focusFieldWhenResumed() async {
            if (focusedField == null) {
              return;
            }
            if (WidgetsBinding.instance.lifecycleState !=
                AppLifecycleState.resumed) {
              final resumed = Completer<void>();
              final listener = AppLifecycleListener(
                onResume: resumed.complete,
              );
              await resumed.future;
              listener.dispose();
            }
            focusedField.requestFocus();
          }

          try {
            final photo = await pickPhoto().whenComplete(
              focusFieldWhenResumed,
            );
            if (photo == null) {
              return;
            }

            try {
              await cachedDiariesNotifier.addImage(
                date: diaryContext.date,
                path: photo.path,
              );
            } finally {
              await photo.delete();
            }
          } on Object catch (e) {
            unawaited(tracker.recordError(e, StackTrace.current));
            if (!context.mounted) {
              return;
            }
            showErrorToast(
              context,
              title: t.error.title,
              description: t.error.description,
            );
            return;
          }

          if (prefsClient.hasShownDiaryImageNotice) {
            return;
          }

          if (!context.mounted) {
            return;
          }

          await showOkAlertDialog(
            context: context,
            title: t.notice.title,
            message: t.notice.message,
            okLabel: t.notice.confirm,
          );

          await prefsClient.setHasShownDiaryImageNotice(shown: true);
        }

        return IconButton(
          key: K.addPhotoButton,
          onPressed: selectImage,
          icon: const Icon(Icons.add_photo_alternate_outlined),
        );
      },
    );
  }
}
