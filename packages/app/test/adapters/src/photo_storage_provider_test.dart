import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:onepage/adapters/adapters.dart';
import 'package:photo_storage/photo_storage.dart';
import 'package:provider_utils/provider_utils.dart';

void main() {
  test('photoEncoderProvider provides an encoder', () {
    final container = ProviderContainer(retry: noRetry);
    addTearDown(container.dispose);

    expect(container.read(photoEncoderProvider), isA<PhotoEncoder>());
  });

  group('photoStorageProvider', () {
    test('is not available before initialization', () {
      final container = ProviderContainer(
        retry: noRetry,
        overrides: [
          photoStorageInitializingProvider.overrideWith(
            (ref) => Completer<PhotoStorage>().future,
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(() => container.read(photoStorageProvider), throwsA(anything));
    });

    test('provides the initialized storage', () async {
      final storage = PhotoStorage(directory: Directory.systemTemp);
      final container = ProviderContainer(
        retry: noRetry,
        overrides: [
          photoStorageInitializingProvider.overrideWith(
            (ref) async => storage,
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(photoStorageInitializingProvider.future);

      expect(container.read(photoStorageProvider), storage);
    });
  });
}
