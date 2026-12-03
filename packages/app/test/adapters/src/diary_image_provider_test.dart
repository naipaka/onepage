import 'dart:io';

import 'package:diary/diary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:onepage/adapters/adapters.dart';
import 'package:photo_storage/photo_storage.dart';
import 'package:provider_utils/provider_utils.dart';

import '../../utils/clients.dart';

void main() {
  group('diaryImageCommandProvider', () {
    test('creates a command with the database and photo storage', () {
      final dbClient = createDbClient();
      final photoStorage = PhotoStorage(directory: Directory.systemTemp);
      final container = ProviderContainer(
        retry: noRetry,
        overrides: [
          dbClientProvider.overrideWithValue(dbClient),
          photoStorageProvider.overrideWithValue(photoStorage),
        ],
      );
      addTearDown(container.dispose);

      final isCommandWithDependencies = isA<DiaryImageCommand>()
          .having((c) => c.dbClient, 'dbClient', dbClient)
          .having(
            (c) => c.photoEncoder,
            'photoEncoder',
            container.read(photoEncoderProvider),
          )
          .having((c) => c.photoStorage, 'photoStorage', photoStorage);
      expect(
        container.read(diaryImageCommandProvider),
        isCommandWithDependencies,
      );
    });
  });
}
