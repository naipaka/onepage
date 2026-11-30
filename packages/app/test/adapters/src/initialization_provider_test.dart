import 'dart:io';

import 'package:configurator/configurator.dart';
import 'package:db_client/db_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:notification_client/notification_client.dart';
import 'package:onepage/adapters/adapters.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:photo_storage/photo_storage.dart';
import 'package:prefs_client/prefs_client.dart';
import 'package:provider_utils/provider_utils.dart';

import '../../utils/clients.dart';

/// A database connection that counts the migrations of its file.
class _FakeDbConnection extends Fake implements DbConnection {
  int migrations = 0;

  @override
  Future<void> ensureDatabaseFileMigration() async => migrations++;
}

void main() {
  group('Initialization', () {
    late _FakeDbConnection dbConnection;
    late Map<String, int> initializations;
    late bool prefsClientFails;
    late ProviderContainer container;

    /// Counts an initialization of [name] and returns [value].
    Future<T> initialize<T>(String name, T value) async {
      initializations.update(name, (count) => count + 1, ifAbsent: () => 1);
      return value;
    }

    setUp(() {
      dbConnection = _FakeDbConnection();
      initializations = {};
      prefsClientFails = false;
      container = ProviderContainer(
        retry: noRetry,
        overrides: [
          dbConnectionProvider.overrideWithValue(dbConnection),
          prefsClientInitializingProvider.overrideWith((ref) async {
            final prefsClient = await initialize<PrefsClient>(
              'prefsClient',
              createPrefsClient(),
            );
            if (prefsClientFails) {
              throw Exception('prefs');
            }
            return prefsClient;
          }),
          photoStorageInitializingProvider.overrideWith(
            (ref) => initialize(
              'photoStorage',
              PhotoStorage(directory: Directory.systemTemp),
            ),
          ),
          packageInfoInitializingProvider.overrideWith(
            (ref) => initialize(
              'packageInfo',
              PackageInfo(
                appName: 'OnePage',
                packageName: 'onepage',
                version: '1.0.0',
                buildNumber: '1',
              ),
            ),
          ),
          configuratorInitializingProvider.overrideWith(
            (ref) => initialize<Configurator>(
              'configurator',
              _FakeConfigurator(),
            ),
          ),
          notificationClientInitializingProvider.overrideWith(
            (ref) => initialize<NotificationClient>(
              'notificationClient',
              createNotificationClient(),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
    });

    /// Starts the initialization, keeping it alive as the app does.
    Future<void> initializeAll() {
      container.listen(initializationProvider, (_, _) {});
      return container.read(initializationProvider.future);
    }

    test('waits for every initialization', () async {
      await initializeAll();

      expect(dbConnection.migrations, 1);
      expect(initializations, {
        'prefsClient': 1,
        'photoStorage': 1,
        'packageInfo': 1,
        'configurator': 1,
        'notificationClient': 1,
      });
    });

    test('retry initializes every provider again after a failure', () async {
      prefsClientFails = true;
      await expectLater(initializeAll(), throwsException);

      prefsClientFails = false;
      container.read(initializationProvider.notifier).retry();
      await container.read(initializationProvider.future);

      expect(dbConnection.migrations, 2);
      expect(initializations, {
        'prefsClient': 2,
        'photoStorage': 2,
        'packageInfo': 2,
        'configurator': 2,
        'notificationClient': 2,
      });
    });
  });
}

class _FakeConfigurator extends Fake implements Configurator;
