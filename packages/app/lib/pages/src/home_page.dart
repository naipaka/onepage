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
import 'package:material_ui/material_ui.dart';
import 'package:photo_client/photo_client.dart';
import 'package:scroll_calendar/scroll_calendar.dart';
import 'package:theme/theme.dart';
import 'package:widgets/widgets.dart';

import '../../adapters/adapters.dart';
import '../../app_asset.dart';
import '../../keys.dart';
import '../../router/src/app_routes.dart';
import '../../widgets/widgets.dart';
import 'search_diary_dialog.dart';

/// {@template onepage.HomePage}
/// Home page when the app is opened.
/// {@endtemplate}
class HomePage extends HookConsumerWidget {
  /// {@macro onepage.HomePage}
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inAppReviewer = ref.watch(inAppReviewerProvider);
    final cachedDiariesNotifier = ref.watch(cachedDiariesProvider.notifier);

    // Get the list of dates for the previous month for calendar display.
    final now = useMemoized(() => clock.now());
    // Get the visible date for the calendar.
    final visibleDateState = useMemoized(() => ValueNotifier(now));

    final diaryController = DefaultDiaryController.of(context);
    final scrollCalendarController = diaryController.scrollCalendarController;

    final isSinglePane = AdaptiveLayoutScope.of(context) is SinglePaneLayout;
    final colorScheme = context.colorScheme;

    Future<void> checkInAppReview() async {
      await switch (inAppReviewer) {
        AsyncData(:final value) => value.checkAndShowReviewIfEligible(),
        _ => Future<void>.value(),
      };
    }

    return Scaffold(
      key: K.homePage,
      appBar: AppBar(
        title: ValueListenableBuilder(
          valueListenable: visibleDateState,
          builder: (context, value, child) {
            return Text(value.yMMMM(context.locale.languageCode));
          },
        ),
        automaticallyImplyLeading: isSinglePane,
        actions: [
          if (isSinglePane) ...[
            HapticIconButton(
              onPressed: () async {
                final selectedDate = await SearchDiaryDialog.show(context);
                if (!context.mounted || selectedDate == null) {
                  return;
                }
                await diaryController.jumpTo(selectedDate);
              },
              icon: const Icon(Icons.search),
            ),
            HapticIconButton(
              key: K.diaryDatePickerButton,
              onPressed: () async {
                final selectedDate = await _DiaryEntryDatePickerDialog.show(
                  context,
                  initialDate: visibleDateState.value,
                );
                if (!context.mounted || selectedDate == null) {
                  return;
                }
                await diaryController.jumpTo(selectedDate);
              },
              icon: const Icon(Icons.calendar_month_outlined),
            ),
          ],
        ],
      ),
      drawer: isSinglePane ? const _Drawer() : null,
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
          child: Consumer(
            builder: (context, ref, child) {
              final cachedDiaries = ref.watch(cachedDiariesProvider);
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
                      controller: scrollCalendarController,
                      dates: dates,
                      loadMoreOlder: cachedDiariesNotifier.loadMoreOlder,
                      loadMoreNewer: cachedDiariesNotifier.loadMoreNewer,
                      onVisibleDateChanged: (date) {
                        visibleDateState.value = date;
                      },
                      loadingIndicator: centerLoadingIndicator,
                      maxContentWidth: 720,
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
                          scrollCalendarController: scrollCalendarController,
                          date: date,
                          diary: diary,
                        );
                      },
                    ),
                  );
                },
              );
            },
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

    final diaries = diariesWithDates?.diaries ?? [];

    final entries = diaries.where((diary) {
      return diary.entry.content.trim().isNotEmpty;
    });
    final entryDates = entries.map((diary) {
      return diary.entry.date;
    }).toSet();

    return CalendarDatePickerDialog(
      initialDate: initialDate,
      markedDates: entryDates,
      // Loads the month to mark its diaries.
      onMonthChanged: cachedDiariesNotifier.loadThrough,
      cancelLabel: t.home.datePickerCancel,
      confirmLabel: t.home.datePickerConfirm,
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
