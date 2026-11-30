import 'package:backup/backup.dart';
import 'package:provider_utils/provider_utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'db_client_provider.dart';
import 'photo_storage_provider.dart';

part 'backup_provider.g.dart';

/// {@macro backup.BackupController}
@riverpod
BackupController backupController(Ref ref) {
  final dbClient = ref.watch(dbClientProvider);
  final dbConnection = ref.watch(dbConnectionProvider);
  final packageInfo = ref.watch(packageInfoProvider);
  final photoStorage = ref.watch(photoStorageProvider);
  return BackupController(
    dbClient: dbClient,
    dbConnection: dbConnection,
    packageInfo: packageInfo,
    photoStorage: photoStorage,
  );
}

/// Restores backups, and creates a new database client after each restore.
@riverpod
class BackupRestorer extends _$BackupRestorer {
  BackupController get _backupController => ref.read(backupControllerProvider);

  @override
  void build() {}

  /// Replaces the database and photos with the contents of [backupFile].
  ///
  /// The current data stays in place if [backupFile] is invalid.
  Future<void> restore(
    BackupFile backupFile, {
    BackupProgressCallback? onProgress,
  }) async {
    try {
      await _backupController.restoreBackupFile(
        backupFile,
        onProgress: onProgress,
      );
    } finally {
      // The restore closes the client even when it fails.
      ref.invalidate(dbClientProvider);
    }
  }
}
