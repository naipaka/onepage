import 'package:device_photos/device_photos.dart';
import 'package:diary/diary.dart';
import 'package:photo_recovery/photo_recovery.dart';
import 'package:photo_storage/photo_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'db_client_provider.dart';
import 'diary_provider.dart';
import 'photo_storage_provider.dart';
import 'prefs_client_provider.dart';

part 'photo_recovery_provider.g.dart';

/// The completed and total photo counts of a running recovery.
typedef PhotoRecoveryStatus = ({int completed, int total});

/// Provides the photos saved on the device.
@Riverpod(keepAlive: true)
DevicePhotos devicePhotos(Ref ref) => const DevicePhotos();

/// A provider that creates a [PhotoRecoveryCommand] instance.
///
/// {@macro photo_recovery.PhotoRecoveryCommand}
@Riverpod(keepAlive: true)
PhotoRecoveryCommand photoRecoveryCommand(Ref ref) {
  final dbClient = ref.watch(dbClientProvider);
  final devicePhotos = ref.watch(devicePhotosProvider);
  final photoStorage = ref.watch(photoStorageProvider);
  return PhotoRecoveryCommand(
    dbClient: dbClient,
    devicePhotos: devicePhotos,
    photoEncoder: const PhotoEncoder(),
    photoStorage: photoStorage,
  );
}

/// Provides how the app can get access to more of the photos to recover.
@riverpod
Future<DevicePhotoAccessOption> devicePhotoAccessOption(Ref ref) async {
  final externalDiaryImages = await ref.watch(
    externalDiaryImagesProvider.future,
  );
  final devicePhotos = ref.watch(devicePhotosProvider);
  return devicePhotos.accessOption([
    for (final image in externalDiaryImages) image.photoId!,
  ]);
}

/// Recovers photos. The state is the progress of the running recovery.
@Riverpod(keepAlive: true)
class PhotoRecovery extends _$PhotoRecovery {
  PhotoRecoveryCommand get _photoRecoveryCommand =>
      ref.read(photoRecoveryCommandProvider);

  DiaryQuery get _diaryQuery => ref.read(diaryQueryProvider);

  DevicePhotos get _devicePhotos => ref.read(devicePhotosProvider);

  bool get _photoRecoveryDismissed => ref.read(photoRecoveryDismissedProvider);

  @override
  PhotoRecoveryStatus? build() => null;

  /// Recovers the photos that the device can read.
  Future<void> recoverFromDevice() async {
    if (state != null) {
      return;
    }
    state = (completed: 0, total: 0);
    await _waitForRecovery(
      _photoRecoveryCommand.recoverFromDevice(onProgress: _updateProgress),
    );
  }

  /// Recovers the photos that the device can read, and returns whether to
  /// remind the user about the photos that remain.
  ///
  /// The user is not reminded after dismissing the reminder, or when the app
  /// can get access to none of the remaining photos.
  Future<bool> recoverAutomatically() async {
    await recoverFromDevice();
    final images = await _diaryQuery.getExternalDiaryImages();
    if (images.isEmpty || _photoRecoveryDismissed) {
      return false;
    }
    final option = await _devicePhotos.accessOption([
      for (final image in images) image.photoId!,
    ]);
    return option != DevicePhotoAccessOption.none;
  }

  /// Asks the user to allow access to the photos to recover and recovers the
  /// allowed ones.
  ///
  /// Returns the number of recovered photos, or null if the user declines.
  Future<int?> recoverRequested() async {
    if (state != null) {
      return null;
    }
    return _waitForRecovery(
      _photoRecoveryCommand.recoverRequested(onProgress: _updateProgress),
    );
  }

  void _updateProgress(int completed, int total) {
    state = (completed: completed, total: total);
  }

  Future<T> _waitForRecovery<T extends int?>(Future<T> recovery) async {
    try {
      final recovered = await recovery;
      if (recovered != null && recovered > 0) {
        ref.invalidate(diariesProvider);
      }
      return recovered;
    } finally {
      state = null;
      ref
        ..invalidate(devicePhotoAccessOptionProvider)
        ..invalidate(externalDiaryImagesProvider);
    }
  }
}
