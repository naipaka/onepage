import 'dart:io';

import 'package:backup/backup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:onepage/adapters/adapters.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:photo_storage/photo_storage.dart';
import 'package:provider_utils/provider_utils.dart';

import '../../utils/clients.dart';

/// A backup controller whose restores fail while [fails] is true.
class _FakeBackupController extends Fake implements BackupController {
  bool fails = false;

  @override
  Future<void> restoreBackupFile(
    BackupFile backupFile, {
    BackupProgressCallback? onProgress,
  }) async {
    if (fails) {
      throw Exception('restore');
    }
  }
}

void main() {
  group('backupControllerProvider', () {
    test('uses the photo storage from its provider', () {
      final photoStorage = PhotoStorage(directory: Directory.systemTemp);
      final container = ProviderContainer(
        retry: noRetry,
        overrides: [
          dbClientProvider.overrideWithValue(createDbClient()),
          packageInfoProvider.overrideWithValue(
            PackageInfo(
              appName: 'OnePage',
              packageName: 'onepage',
              version: '1.0.0',
              buildNumber: '1',
            ),
          ),
          photoStorageProvider.overrideWithValue(photoStorage),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(backupControllerProvider);

      expect(controller, isA<BackupController>());
      expect(controller.photoStorage, photoStorage);
    });
  });

  group('BackupRestorer', () {
    const backupFile = BackupFile(path: 'backup.zip', isLegacy: false);
    late _FakeBackupController backupController;
    late int dbClientBuilds;
    late ProviderContainer container;

    setUp(() {
      backupController = _FakeBackupController();
      dbClientBuilds = 0;
      container = ProviderContainer(
        retry: noRetry,
        overrides: [
          backupControllerProvider.overrideWithValue(backupController),
          dbClientProvider.overrideWith((ref) {
            dbClientBuilds++;
            return createDbClient();
          }),
        ],
      );
      addTearDown(container.dispose);
      container
        ..listen(backupRestorerProvider, (_, _) {})
        ..listen(dbClientProvider, (_, _) {});
    });

    test('creates a new database client after a restore', () async {
      await container.read(backupRestorerProvider.notifier).restore(backupFile);
      container.read(dbClientProvider);

      expect(dbClientBuilds, 2);
    });

    test('creates a new database client after a failed restore', () async {
      backupController.fails = true;

      await expectLater(
        container.read(backupRestorerProvider.notifier).restore(backupFile),
        throwsException,
      );
      container.read(dbClientProvider);

      expect(dbClientBuilds, 2);
    });
  });
}
