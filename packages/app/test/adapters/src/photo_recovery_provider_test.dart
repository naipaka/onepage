import 'dart:io';

import 'package:clock/clock.dart';
import 'package:db_client/db_client.dart';
import 'package:device_photos/device_photos.dart';
import 'package:diary/diary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:onepage/adapters/adapters.dart';
import 'package:photo_storage/photo_storage.dart';
import 'package:provider_utils/provider_utils.dart';

import '../../golden/golden_fakes.dart';
import '../../utils/clients.dart';

/// A query that finds [images] outside the app.
class _FakeDiaryQuery extends Fake implements DiaryQuery {
  new(this.images);

  final List<DiaryImage> images;

  @override
  Future<List<DiaryImage>> getExternalDiaryImages() async => images;
}

void main() {
  group('photoRecoveryCommandProvider', () {
    test('uses the photo storage and the device photos', () {
      final photoStorage = PhotoStorage(directory: Directory.systemTemp);
      final container = ProviderContainer(
        retry: noRetry,
        overrides: [
          dbClientProvider.overrideWithValue(createDbClient()),
          photoStorageProvider.overrideWithValue(photoStorage),
        ],
      );
      addTearDown(container.dispose);

      final command = container.read(photoRecoveryCommandProvider);

      expect(command.photoStorage, photoStorage);
      expect(command.devicePhotos, container.read(devicePhotosProvider));
      expect(command.photoEncoder, container.read(photoEncoderProvider));
    });
  });

  group('PhotoRecovery.recoverAutomatically', () {
    final image = DiaryImage(
      id: 1,
      diaryId: 1,
      photoId: 'photo',
      createdAt: clock.now(),
      updatedAt: clock.now(),
    );

    Future<bool> recoverAutomatically({
      List<DiaryImage>? images,
      bool dismissed = false,
      DevicePhotoAccessOption option = DevicePhotoAccessOption.requestPhotos,
    }) {
      final container = ProviderContainer(
        retry: noRetry,
        overrides: [
          photoRecoveryCommandProvider.overrideWithValue(
            FakePhotoRecoveryCommand(),
          ),
          diaryQueryProvider.overrideWithValue(
            _FakeDiaryQuery(images ?? [image]),
          ),
          devicePhotosProvider.overrideWithValue(
            FakeDevicePhotos(option: option),
          ),
          prefsClientProvider.overrideWithValue(
            createPrefsClient(photoRecoveryDismissed: dismissed),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container
          .read(photoRecoveryProvider.notifier)
          .recoverAutomatically();
    }

    test('reminds about the photos that remain', () async {
      expect(await recoverAutomatically(), isTrue);
    });

    test('does not remind when no photo remains', () async {
      expect(await recoverAutomatically(images: []), isFalse);
    });

    test('does not remind after the user dismissed it', () async {
      expect(await recoverAutomatically(dismissed: true), isFalse);
    });

    test('does not remind when the app can get no more access', () async {
      expect(
        await recoverAutomatically(option: DevicePhotoAccessOption.none),
        isFalse,
      );
    });
  });
}
