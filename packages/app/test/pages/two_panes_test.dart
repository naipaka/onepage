import 'dart:io';

import 'package:clock/clock.dart';
import 'package:db_client/db_client.dart';
import 'package:db_client/testing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:onepage/adapters/adapters.dart';
import 'package:onepage/app_layout_sizes.dart';
import 'package:onepage/keys.dart';
import 'package:onepage/pages/pages.dart';
import 'package:onepage/router/router.dart';
import 'package:onepage/widgets/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:photo_storage/photo_storage.dart';
import 'package:provider_utils/provider_utils.dart';
import 'package:theme/theme.dart';
import 'package:widgets/widgets.dart';

import '../golden/golden_fakes.dart';
import '../utils/clients.dart';

const _wide = Size(1280, 800);
const _narrow = Size(400, 800);

final _today = DateTime(2025, 1, 15);

void main() {
  group('the app in a wide window', () {
    late DbClient dbClient;
    late GoRouter router;

    setUp(() {
      dbClient = createDbClient();
    });

    Future<void> resize(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
    }

    void testApp(
      String description,
      Future<void> Function(WidgetTester tester) body, {
      Size size = _wide,
    }) {
      testWidgets(
        description,
        (tester) => withClock(Clock.fixed(_today), () async {
          LocaleSettings.setLocaleRawSync('en');
          tester.view
            ..physicalSize = size
            ..devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          router = GoRouter(routes: $appRoutes);
          addTearDown(router.dispose);

          await tester.pumpWidget(
            ProviderScope(
              retry: noRetry,
              overrides: [
                devicePhotosProvider.overrideWithValue(FakeDevicePhotos()),
                photoRecoveryCommandProvider.overrideWithValue(
                  FakePhotoRecoveryCommand(),
                ),
                dbClientProvider.overrideWithValue(dbClient),
                prefsClientProvider.overrideWithValue(createPrefsClient()),
                trackerProvider.overrideWithValue(createTracker()),
                inAppReviewerProvider.overrideWith(
                  (ref) async => createInAppReviewer(),
                ),
                notificationClientInitializingProvider.overrideWith(
                  (ref) async => createNotificationClient(),
                ),
                packageInfoProvider.overrideWithValue(
                  PackageInfo(
                    appName: 'OnePage',
                    packageName: 'com.naipaka.onepage',
                    version: '1.0.0',
                    buildNumber: '1',
                  ),
                ),
                photoStorageProvider.overrideWithValue(
                  PhotoStorage(directory: Directory.systemTemp),
                ),
              ],
              child: TranslationProvider(
                child: MaterialApp.router(
                  theme: appLightThemeData,
                  localizationsDelegates: localizationsDelegates,
                  supportedLocales: AppLocaleUtils.supportedLocales,
                  locale: const Locale('en'),
                  routerConfig: router,
                  builder: (_, child) => AdaptiveLayoutScope(
                    sizes: appLayoutSizes,
                    child: child!,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await body(tester);
          // Saves the text that the test typed.
          await tester.pump(const Duration(seconds: 3));
        }),
        variant: const TargetPlatformVariant({
          TargetPlatform.iOS,
          TargetPlatform.android,
        }),
      );
    }

    final rail = find.byType(NavigationPaneRail);
    final calendar = find.byType(MonthCalendar);

    Finder railItem(String label) {
      return find.descendant(of: rail, matching: find.text(label));
    }

    Finder backButtonOf(Type page) {
      return find.descendant(
        of: find.byType(page),
        matching: find.byType(BackButton),
      );
    }

    /// Taps an item of the rail and shows only the next frame.
    Future<void> tapRailItem(WidgetTester tester, String label) async {
      await tester.tap(railItem(label));
      await tester.pump();
      await tester.pump();
    }

    testApp('shows the rail, the calendar, and the diary', (tester) async {
      expect(tester.getRect(rail), const Rect.fromLTWH(0, 0, 88, 800));
      expect(calendar, findsOneWidget);
      expect(
        tester.getRect(find.byKey(K.homePage)),
        const Rect.fromLTRB(456, 0, 1280, 800),
      );
      expect(find.byTooltip('Open navigation menu'), findsNothing);
      expect(find.byKey(K.diaryDatePickerButton), findsNothing);
      expect(railItem('Recover Photos'), findsNothing);
    });

    testApp('shows no rail in a narrow window', size: _narrow, (tester) async {
      expect(rail, findsNothing);
      expect(calendar, findsNothing);
      expect(find.byKey(K.diaryDatePickerButton), findsOneWidget);
    });

    testApp('switches the page of the pane at once', (tester) async {
      await tapRailItem(tester, 'Notifications');

      expect(
        tester.getRect(find.byType(NotificationsPage)),
        const Rect.fromLTRB(88, 0, 456, 800),
      );
      expect(backButtonOf(NotificationsPage), findsNothing);
      expect(calendar, findsNothing);

      await tapRailItem(tester, 'Backup');

      expect(find.byType(NotificationsPage), findsNothing);
      expect(
        tester.getRect(find.byType(BackupPage)),
        const Rect.fromLTRB(88, 0, 456, 800),
      );

      await tapRailItem(tester, 'Calendar');

      expect(find.byType(BackupPage), findsNothing);
      expect(calendar, findsOneWidget);
    });

    testApp('shows the photo recovery when photos are outside the app', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final diary = await dbClient.insertDiary(content: '', date: _today);
        await insertExternalDiaryImage(
          dbClient,
          diaryId: diary.id,
          photoId: 'a',
        );
      });
      ProviderScope.containerOf(
        tester.element(rail),
      ).invalidate(externalDiaryImagesProvider);
      await tester.pumpAndSettle();

      await tapRailItem(tester, 'Recover Photos');

      expect(
        tester.getRect(find.byType(PhotoRecoveryPage)),
        const Rect.fromLTRB(88, 0, 456, 800),
      );
      expect(backButtonOf(PhotoRecoveryPage), findsNothing);
    });

    testApp('moves to a page of a page inside the pane', (tester) async {
      await tapRailItem(tester, 'Settings');
      await tester.tap(find.text('Haptic Feedback'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        ModalRoute.of(
          tester.element(find.byType(HapticFeedbackPage)),
        )!.animation!.isCompleted,
        isFalse,
      );

      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.byType(HapticFeedbackPage)),
        const Rect.fromLTRB(88, 0, 456, 800),
      );

      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(HapticFeedbackPage), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.byType(HapticFeedbackPage), findsNothing);
      expect(find.byType(SettingsPage), findsOneWidget);
    });

    testApp('leaves a page of a page at once for another item', (
      tester,
    ) async {
      await tapRailItem(tester, 'Settings');
      await tester.tap(find.text('Haptic Feedback'));
      await tester.pumpAndSettle();

      await tapRailItem(tester, 'Notifications');

      expect(find.byType(HapticFeedbackPage), findsNothing);
      expect(find.byType(SettingsPage), findsNothing);
      expect(find.byType(NotificationsPage), findsOneWidget);
    });

    testApp('goes back from a page of a page to the calendar', (
      tester,
    ) async {
      await tapRailItem(tester, 'Settings');
      await tester.tap(find.text('Haptic Feedback'));
      await tester.pumpAndSettle();

      await tester.tap(railItem('Calendar'));
      await tester.pumpAndSettle();

      expect(find.byType(HapticFeedbackPage), findsNothing);
      expect(find.byType(SettingsPage), findsNothing);
      expect(calendar, findsOneWidget);
    });

    testApp('edits the diary next to a page', (tester) async {
      await tapRailItem(tester, 'Notifications');
      await tester.enterText(find.byKey(K.diaryTextField(_today)), 'text');
      await tester.pumpAndSettle();

      expect(find.text('text'), findsOneWidget);
      expect(find.byType(NotificationsPage), findsOneWidget);
    });

    testApp('jumps to the date tapped in the calendar', (tester) async {
      await tester.tap(
        find.descendant(of: calendar, matching: find.text('2')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(K.diaryTextField(DateTime(2025, 1, 2))).hitTestable(),
        findsOneWidget,
      );
    });

    testApp('jumps to the date of a shortcut of the calendar', (tester) async {
      final shortcut = find.text('1 month ago');
      await tester.ensureVisible(shortcut);
      await tester.pumpAndSettle();
      await tester.tap(shortcut);
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: calendar, matching: find.text('December 2024')),
        findsOneWidget,
      );
      expect(
        find.byKey(K.diaryTextField(DateTime(2024, 12, 15))).hitTestable(),
        findsOneWidget,
      );
    });

    testApp('searches the diary from the rail', (tester) async {
      await tester.tap(railItem('Search'));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
    });

    testApp('jumps to the date of a result searched from the rail', (
      tester,
    ) async {
      final date = DateTime(2024, 6, 3);
      await tester.runAsync(() async {
        await dbClient.insertDiary(content: 'cafe', date: date);
      });
      final dialog = find.byType(Dialog);
      await tester.tap(railItem('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(of: dialog, matching: find.byType(TextField)),
        'cafe',
      );
      // Waits for the search after typing stops.
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(InkWell),
          matching: find.text('cafe', findRichText: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(dialog, findsNothing);
      expect(
        find.byKey(K.diaryTextField(date)).hitTestable(),
        findsOneWidget,
      );
    });

    testApp('shows no back button on the license page', (tester) async {
      await tapRailItem(tester, 'License');
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(AppLicensePage), findsOneWidget);
      expect(backButtonOf(AppLicensePage), findsNothing);

      tester.view.physicalSize = _narrow;
      await tester.pump(const Duration(seconds: 1));

      expect(backButtonOf(AppLicensePage), findsOneWidget);
    });

    testApp('goes back from a license to the licenses in the pane', (
      tester,
    ) async {
      LicenseRegistry.reset();
      addTearDown(LicenseRegistry.reset);
      LicenseRegistry.addLicense(
        () => Stream.value(
          const LicenseEntryWithLineBreaks(['a package'], 'a license'),
        ),
      );
      await tapRailItem(tester, 'License');
      await tester.pumpAndSettle();
      await tester.tap(find.text('a package'));
      await tester.pumpAndSettle();
      expect(find.text('a license'), findsOneWidget);
      expect(backButtonOf(PackageLicensePage), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('a license'), findsNothing);
      expect(find.text('a package'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(AppLicensePage), findsNothing);
      expect(calendar, findsOneWidget);
    });

    testApp('does not close a page with a swipe from the edge', (
      tester,
    ) async {
      await tapRailItem(tester, 'Notifications');
      await tester.dragFrom(const Offset(90, 400), const Offset(300, 0));
      await tester.pumpAndSettle();

      expect(find.byType(NotificationsPage), findsOneWidget);
    });

    testApp('keeps the state of a page when the layout changes', (
      tester,
    ) async {
      await tapRailItem(tester, 'Export');
      await tester.tap(find.text('CSV'));
      await tester.pumpAndSettle();

      Set<Object?> selectedFormat() {
        return tester
            .widget<SegmentedButton<Object?>>(
              find.bySubtype<SegmentedButton<Object?>>(),
            )
            .selected;
      }

      final selected = selectedFormat();

      await resize(tester, _narrow);

      expect(tester.getSize(find.byType(ExportPage)), _narrow);
      expect(find.byKey(K.homePage), findsNothing);
      expect(backButtonOf(ExportPage), findsOneWidget);
      expect(selectedFormat(), selected);

      await resize(tester, _wide);

      expect(tester.getSize(find.byType(ExportPage)).width, 368);
      expect(
        tester.getRect(find.byKey(K.homePage)),
        const Rect.fromLTRB(456, 0, 1280, 800),
      );
      expect(backButtonOf(ExportPage), findsNothing);
      expect(selectedFormat(), selected);
    });

    testApp('keeps the diary still when a page of a phone moves to the pane', (
      tester,
    ) async {
      const BackupRouteData().go(tester.element(find.byKey(K.homePage)));
      await tester.pumpAndSettle();
      await resize(tester, _wide);

      expect(
        tester.getRect(find.byKey(K.homePage)),
        const Rect.fromLTRB(456, 0, 1280, 800),
      );
    }, size: _narrow);

    testApp('keeps the focus and the text when the layout changes', (
      tester,
    ) async {
      final field = find.byKey(K.diaryTextField(_today));
      await tapRailItem(tester, 'Notifications');
      await tester.enterText(field, 'text');
      await tapRailItem(tester, 'Calendar');
      await tester.enterText(field, 'another');
      final focused = FocusManager.instance.primaryFocus;

      await resize(tester, _narrow);

      expect(find.text('another'), findsOneWidget);
      expect(FocusManager.instance.primaryFocus, focused);

      await resize(tester, _wide);

      expect(find.text('another'), findsOneWidget);
      expect(FocusManager.instance.primaryFocus, focused);
    });

    testApp('closes the drawer when the window widens', size: _narrow, (
      tester,
    ) async {
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      expect(find.byType(Drawer), findsOneWidget);

      await resize(tester, _wide);

      expect(find.byType(Drawer), findsNothing);
      expect(rail, findsOneWidget);
    });
  });
}
