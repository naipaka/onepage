// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: duplicate_ignore, type=lint, implicit_dynamic_parameter, implicit_dynamic_type, implicit_dynamic_method, strict_raw_type

part of 'backup_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// {@macro backup.BackupController}

@ProviderFor(backupController)
final backupControllerProvider = BackupControllerProvider._();

/// {@macro backup.BackupController}

final class BackupControllerProvider
    extends
        $FunctionalProvider<
          BackupController,
          BackupController,
          BackupController
        >
    with $Provider<BackupController> {
  /// {@macro backup.BackupController}
  BackupControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupControllerHash();

  @$internal
  @override
  $ProviderElement<BackupController> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BackupController create(Ref ref) {
    return backupController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackupController value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackupController>(value),
    );
  }
}

String _$backupControllerHash() => r'632c01d9dc8d85889092fc103b782735388bab99';

/// Restores backups, and creates a new database client after each restore.

@ProviderFor(BackupRestorer)
final backupRestorerProvider = BackupRestorerProvider._();

/// Restores backups, and creates a new database client after each restore.
final class BackupRestorerProvider
    extends $NotifierProvider<BackupRestorer, void> {
  /// Restores backups, and creates a new database client after each restore.
  BackupRestorerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupRestorerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupRestorerHash();

  @$internal
  @override
  BackupRestorer create() => BackupRestorer();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$backupRestorerHash() => r'412f2cf9607117585b8c228838597cd1b886ba11';

/// Restores backups, and creates a new database client after each restore.

abstract class _$BackupRestorer extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
