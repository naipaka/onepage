// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: duplicate_ignore, type=lint, implicit_dynamic_parameter, implicit_dynamic_type, implicit_dynamic_method, strict_raw_type

part of 'initialization_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Initializes the providers that need to initialize asynchronously once at
/// startup, at the same time.

@ProviderFor(Initialization)
final initializationProvider = InitializationProvider._();

/// Initializes the providers that need to initialize asynchronously once at
/// startup, at the same time.
final class InitializationProvider
    extends $AsyncNotifierProvider<Initialization, void> {
  /// Initializes the providers that need to initialize asynchronously once at
  /// startup, at the same time.
  InitializationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'initializationProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$initializationHash();

  @$internal
  @override
  Initialization create() => Initialization();
}

String _$initializationHash() => r'a54f10eb1aa9f1bae20a4c3136a5199191d8c2ac';

/// Initializes the providers that need to initialize asynchronously once at
/// startup, at the same time.

abstract class _$Initialization extends $AsyncNotifier<void> {
  FutureOr<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
