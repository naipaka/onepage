@Tags(['golden'])
library;

import 'dart:io';
import 'dart:ui';

import 'package:db_client/db_client.dart';
import 'package:db_client/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:onepage/adapters/adapters.dart';
import 'package:onepage/keys.dart';
import 'package:onepage/router/router.dart';
import 'package:photo_storage/photo_storage.dart';
import 'package:widgets/widgets.dart';

import '../../utils/clients.dart';
import '../golden_fakes.dart';
import '../golden_test_helpers.dart';

/// The iPad Pro 13-inch in landscape.
const _iPad = Size(1376, 1032);

/// An Android tablet of 7 inches in landscape, whose rail scrolls.
const _smallTablet = Size(960, 600);

/// The inner screen of the Pixel Fold in landscape.
const _pixelFold = Size(841, 701);

/// Today in the images, a few days after the start of a month.
final _now = DateTime(2025, 2, 3, 12);

/// The diary texts of a language, some of which are longer than a line.
typedef _Texts = ({String rain, String walk, String today});

const _english = (
  rain: 'It rained all day, so I stayed in and read a book.',
  walk:
      'Went for a walk before work. The air was cold and clear, and the '
      'river was brighter than I had ever seen it. On the way back I bought '
      'bread at the new bakery.',
  today: 'Tried the new cafe near the station.',
);

const _japanese = (
  rain: '一日中雨だったので、家で本を読んだ。',
  walk:
      '仕事の前に散歩した。空気が冷たくて澄んでいて、川がいつもより明るく'
      '見えた。帰りに新しくできたパン屋でパンを買った。焼きたてだった。',
  today: '駅の近くの新しいカフェに行ってみた。',
);

/// Days with a text, with a photo, and with a photo missing from the app,
/// around [_now].
Future<(DbClient, PhotoStorage)> _diaries(
  WidgetTester tester,
  _Texts texts,
) async {
  final dbClient = createDbClient();
  final storage = await tester.runAsync(() async {
    final directory = await Directory.systemTemp.createTemp('photos');
    addTearDown(() => directory.delete(recursive: true));
    final storage = PhotoStorage(directory: directory);

    final withPhoto = await dbClient.insertDiary(
      content: texts.walk,
      date: DateTime(2025, 2),
    );
    await dbClient.insertDiaryImage(
      diaryId: withPhoto.id,
      fileName: await GoldenTestHelpers.savePhoto(storage),
    );
    final withMissingPhoto = await dbClient.insertDiary(
      content: texts.rain,
      date: DateTime(2025, 2, 2),
    );
    await insertExternalDiaryImage(
      dbClient,
      diaryId: withMissingPhoto.id,
      photoId: 'a',
    );
    await dbClient.insertDiary(content: texts.today, date: _now);
    return storage;
  });
  return (dbClient, storage!);
}

void main() {
  group('Two Panes Golden Tests', () {
    Future<void> expectGoldenMatches(
      WidgetTester tester,
      String name, {
      required GoldenVariant variant,
      required Size size,
      List<DisplayFeature> displayFeatures = const [],
      String? location,
      Future<void> Function(WidgetTester tester)? act,
    }) async {
      final (dbClient, photoStorage) = await _diaries(
        tester,
        switch (variant.locale.languageCode) {
          'ja' => _japanese,
          _ => _english,
        },
      );
      final router = GoRouter(
        routes: $appRoutes,
        initialLocation: location,
      );
      addTearDown(router.dispose);
      await GoldenTestHelpers.expectGoldenMatches(
        tester,
        Router.withConfig(config: router),
        'two_panes_$name',
        variant: variant,
        size: size,
        displayFeatures: displayFeatures,
        now: _now,
        dbClient: dbClient,
        photoStorage: photoStorage,
        overrides: [
          devicePhotosProvider.overrideWithValue(FakeDevicePhotos()),
          photoRecoveryCommandProvider.overrideWithValue(
            FakePhotoRecoveryCommand(),
          ),
        ],
        act: act,
      );
    }

    final pages = {
      'notifications': const NotificationsRouteData().location,
      'backup': const BackupRouteData().location,
      'photo_recovery': const PhotoRecoveryRouteData().location,
      'export': const ExportRouteData().location,
      'settings': const SettingsRouteData().location,
      'haptic_feedback': const HapticFeedbackRouteData().location,
      'license': const LicenseRouteData().location,
    };

    for (final variant in GoldenVariant.values) {
      testWidgets('renders the calendar and the diary on a tablet with '
          '${variant.suffix}', (tester) async {
        await expectGoldenMatches(
          tester,
          'tablet',
          variant: variant,
          size: _iPad,
          act: (tester) async {
            // Selects the second day of the month.
            await tester.tap(
              find.descendant(
                of: find.byType(MonthCalendar),
                matching: find.text('2'),
              ),
            );
            await tester.pumpAndSettle();
          },
        );
      });

      testWidgets('renders the calendar and the diary on a small tablet with '
          '${variant.suffix}', (tester) async {
        await expectGoldenMatches(
          tester,
          'small_tablet',
          variant: variant,
          size: _smallTablet,
        );
      });

      testWidgets('renders the calendar and the diary on both sides of a '
          'half-open fold with ${variant.suffix}', (tester) async {
        await expectGoldenMatches(
          tester,
          'half_open',
          variant: variant,
          size: _pixelFold,
          displayFeatures: [
            DisplayFeature(
              bounds: Rect.fromLTRB(420, 0, 420, _pixelFold.height),
              type: DisplayFeatureType.fold,
              state: DisplayFeatureState.postureHalfOpened,
            ),
          ],
        );
      });

      testWidgets('renders the toolbar of the keyboard over the diary with '
          '${variant.suffix}', (tester) async {
        await expectGoldenMatches(
          tester,
          'editing',
          variant: variant,
          size: _iPad,
          act: (tester) async {
            // The height of the keyboard of an iPad Pro 13-inch in landscape.
            tester.view.viewInsets = const FakeViewPadding(bottom: 426);
            await tester.tap(find.byKey(K.diaryTextField(_now)));
            // The cursor keeps blinking, so the frames never settle.
            await tester.pump();
            await tester.pump(const Duration(seconds: 1));
          },
        );
      });

      for (final MapEntry(key: name, value: location) in pages.entries) {
        testWidgets('renders the $name page in the pane with '
            '${variant.suffix}', (tester) async {
          await expectGoldenMatches(
            tester,
            name,
            variant: variant,
            size: _pixelFold,
            location: location,
          );
        });
      }
    }
  });
}
