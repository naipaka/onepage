// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: duplicate_ignore, type=lint, implicit_dynamic_parameter, implicit_dynamic_type, implicit_dynamic_method, strict_raw_type

part of 'photo_storage_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provider for the encoder that compresses photos before they are stored.

@ProviderFor(photoEncoder)
final photoEncoderProvider = PhotoEncoderProvider._();

/// Provider for the encoder that compresses photos before they are stored.

final class PhotoEncoderProvider
    extends $FunctionalProvider<PhotoEncoder, PhotoEncoder, PhotoEncoder>
    with $Provider<PhotoEncoder> {
  /// Provider for the encoder that compresses photos before they are stored.
  PhotoEncoderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'photoEncoderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$photoEncoderHash();

  @$internal
  @override
  $ProviderElement<PhotoEncoder> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PhotoEncoder create(Ref ref) {
    return photoEncoder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PhotoEncoder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PhotoEncoder>(value),
    );
  }
}

String _$photoEncoderHash() => r'5ecf4ef8c26143bb07f1349e98edb34380f4b7f1';

/// Creates the photo file storage once at startup.

@ProviderFor(photoStorageInitializing)
final photoStorageInitializingProvider = PhotoStorageInitializingProvider._();

/// Creates the photo file storage once at startup.

final class PhotoStorageInitializingProvider
    extends
        $FunctionalProvider<
          AsyncValue<PhotoStorage>,
          PhotoStorage,
          FutureOr<PhotoStorage>
        >
    with $FutureModifier<PhotoStorage>, $FutureProvider<PhotoStorage> {
  /// Creates the photo file storage once at startup.
  PhotoStorageInitializingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'photoStorageInitializingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$photoStorageInitializingHash();

  @$internal
  @override
  $FutureProviderElement<PhotoStorage> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PhotoStorage> create(Ref ref) {
    return photoStorageInitializing(ref);
  }
}

String _$photoStorageInitializingHash() =>
    r'7d594e620d4ede7fb202b096638b77c958329086';

/// Provider for the photo file storage.
///
/// Throws until [photoStorageInitializingProvider] completes, which
/// `initializationProvider` waits for before the app shows any page.

@ProviderFor(photoStorage)
final photoStorageProvider = PhotoStorageProvider._();

/// Provider for the photo file storage.
///
/// Throws until [photoStorageInitializingProvider] completes, which
/// `initializationProvider` waits for before the app shows any page.

final class PhotoStorageProvider
    extends $FunctionalProvider<PhotoStorage, PhotoStorage, PhotoStorage>
    with $Provider<PhotoStorage> {
  /// Provider for the photo file storage.
  ///
  /// Throws until [photoStorageInitializingProvider] completes, which
  /// `initializationProvider` waits for before the app shows any page.
  PhotoStorageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'photoStorageProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$photoStorageHash();

  @$internal
  @override
  $ProviderElement<PhotoStorage> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PhotoStorage create(Ref ref) {
    return photoStorage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PhotoStorage value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PhotoStorage>(value),
    );
  }
}

String _$photoStorageHash() => r'202b47322900b61c74a5d619ff587d41338aa8d9';
