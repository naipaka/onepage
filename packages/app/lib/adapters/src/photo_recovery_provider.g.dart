// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: duplicate_ignore, type=lint, implicit_dynamic_parameter, implicit_dynamic_type, implicit_dynamic_method, strict_raw_type

part of 'photo_recovery_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the photos saved on the device.

@ProviderFor(devicePhotos)
final devicePhotosProvider = DevicePhotosProvider._();

/// Provides the photos saved on the device.

final class DevicePhotosProvider
    extends $FunctionalProvider<DevicePhotos, DevicePhotos, DevicePhotos>
    with $Provider<DevicePhotos> {
  /// Provides the photos saved on the device.
  DevicePhotosProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'devicePhotosProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$devicePhotosHash();

  @$internal
  @override
  $ProviderElement<DevicePhotos> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DevicePhotos create(Ref ref) {
    return devicePhotos(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DevicePhotos value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DevicePhotos>(value),
    );
  }
}

String _$devicePhotosHash() => r'd984dd9cd060876d1bee000148155627bc580fa7';

/// A provider that creates a [PhotoRecoveryCommand] instance.
///
/// {@macro photo_recovery.PhotoRecoveryCommand}

@ProviderFor(photoRecoveryCommand)
final photoRecoveryCommandProvider = PhotoRecoveryCommandProvider._();

/// A provider that creates a [PhotoRecoveryCommand] instance.
///
/// {@macro photo_recovery.PhotoRecoveryCommand}

final class PhotoRecoveryCommandProvider
    extends
        $FunctionalProvider<
          PhotoRecoveryCommand,
          PhotoRecoveryCommand,
          PhotoRecoveryCommand
        >
    with $Provider<PhotoRecoveryCommand> {
  /// A provider that creates a [PhotoRecoveryCommand] instance.
  ///
  /// {@macro photo_recovery.PhotoRecoveryCommand}
  PhotoRecoveryCommandProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'photoRecoveryCommandProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$photoRecoveryCommandHash();

  @$internal
  @override
  $ProviderElement<PhotoRecoveryCommand> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PhotoRecoveryCommand create(Ref ref) {
    return photoRecoveryCommand(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PhotoRecoveryCommand value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PhotoRecoveryCommand>(value),
    );
  }
}

String _$photoRecoveryCommandHash() =>
    r'6d9316fa8b87c7e3cc91d62460be9145e380fa19';

/// Provides how the app can get access to more of the photos to recover.

@ProviderFor(devicePhotoAccessOption)
final devicePhotoAccessOptionProvider = DevicePhotoAccessOptionProvider._();

/// Provides how the app can get access to more of the photos to recover.

final class DevicePhotoAccessOptionProvider
    extends
        $FunctionalProvider<
          AsyncValue<DevicePhotoAccessOption>,
          DevicePhotoAccessOption,
          FutureOr<DevicePhotoAccessOption>
        >
    with
        $FutureModifier<DevicePhotoAccessOption>,
        $FutureProvider<DevicePhotoAccessOption> {
  /// Provides how the app can get access to more of the photos to recover.
  DevicePhotoAccessOptionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'devicePhotoAccessOptionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$devicePhotoAccessOptionHash();

  @$internal
  @override
  $FutureProviderElement<DevicePhotoAccessOption> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DevicePhotoAccessOption> create(Ref ref) {
    return devicePhotoAccessOption(ref);
  }
}

String _$devicePhotoAccessOptionHash() =>
    r'6fb4af9ca0ddd6709a3278bbaa2774d2907f7d69';

/// Recovers photos. The state is the progress of the running recovery.

@ProviderFor(PhotoRecovery)
final photoRecoveryProvider = PhotoRecoveryProvider._();

/// Recovers photos. The state is the progress of the running recovery.
final class PhotoRecoveryProvider
    extends $NotifierProvider<PhotoRecovery, PhotoRecoveryStatus?> {
  /// Recovers photos. The state is the progress of the running recovery.
  PhotoRecoveryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'photoRecoveryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$photoRecoveryHash();

  @$internal
  @override
  PhotoRecovery create() => PhotoRecovery();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PhotoRecoveryStatus? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PhotoRecoveryStatus?>(value),
    );
  }
}

String _$photoRecoveryHash() => r'305df0a3eb188e2e814a4893940d982dd022a3a7';

/// Recovers photos. The state is the progress of the running recovery.

abstract class _$PhotoRecovery extends $Notifier<PhotoRecoveryStatus?> {
  PhotoRecoveryStatus? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PhotoRecoveryStatus?, PhotoRecoveryStatus?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PhotoRecoveryStatus?, PhotoRecoveryStatus?>,
              PhotoRecoveryStatus?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
