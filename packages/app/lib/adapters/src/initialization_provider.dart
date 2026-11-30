import 'package:provider_utils/provider_utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'configurator_provider.dart';
import 'db_client_provider.dart';
import 'notification_client_provider.dart';
import 'photo_storage_provider.dart';
import 'prefs_client_provider.dart';

part 'initialization_provider.g.dart';

/// Initializes the providers that need to initialize asynchronously once at
/// startup, at the same time.
@Riverpod(keepAlive: true)
class Initialization extends _$Initialization {
  @override
  Future<void> build() async {
    final dbConnection = ref.watch(dbConnectionProvider);
    final prefsClientInitializing = ref.watch(
      prefsClientInitializingProvider.future,
    );
    final photoStorageInitializing = ref.watch(
      photoStorageInitializingProvider.future,
    );
    final packageInfoInitializing = ref.watch(
      packageInfoInitializingProvider.future,
    );
    final configuratorInitializing = ref.watch(
      configuratorInitializingProvider.future,
    );
    final notificationClientInitializing = ref.watch(
      notificationClientInitializingProvider.future,
    );

    await Future.wait([
      dbConnection.ensureDatabaseFileMigration(),
      prefsClientInitializing,
      photoStorageInitializing,
      packageInfoInitializing,
      configuratorInitializing,
      notificationClientInitializing,
    ]);
  }

  /// Initializes the providers again after a failed initialization.
  void retry() {
    ref
      ..invalidate(prefsClientInitializingProvider)
      ..invalidate(photoStorageInitializingProvider)
      ..invalidate(packageInfoInitializingProvider)
      ..invalidate(configuratorInitializingProvider)
      ..invalidate(notificationClientInitializingProvider)
      ..invalidateSelf();
  }
}
