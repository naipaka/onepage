import 'package:native_image_compressor/native_image_compressor.dart';
import 'package:photo_storage/photo_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'photo_storage_provider.g.dart';

/// Provider for the encoder that compresses photos before they are stored.
@Riverpod(keepAlive: true)
PhotoEncoder photoEncoder(Ref ref) => PhotoEncoder(NativeImageCompressor());

/// Creates the photo file storage once at startup.
@Riverpod(keepAlive: true)
Future<PhotoStorage> photoStorageInitializing(Ref ref) => PhotoStorage.create();

/// Provider for the photo file storage.
///
/// Throws until [photoStorageInitializingProvider] completes, which
/// `initializationProvider` waits for before the app shows any page.
@Riverpod(keepAlive: true)
PhotoStorage photoStorage(Ref ref) {
  return ref.watch(photoStorageInitializingProvider).requireValue;
}
