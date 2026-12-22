// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'licenses_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The licenses of the packages the app is built with, from
/// [LicenseRegistry].

@ProviderFor(licenses)
final licensesProvider = LicensesProvider._();

/// The licenses of the packages the app is built with, from
/// [LicenseRegistry].

final class LicensesProvider
    extends
        $FunctionalProvider<AsyncValue<Licenses>, Licenses, FutureOr<Licenses>>
    with $FutureModifier<Licenses>, $FutureProvider<Licenses> {
  /// The licenses of the packages the app is built with, from
  /// [LicenseRegistry].
  LicensesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'licensesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$licensesHash();

  @$internal
  @override
  $FutureProviderElement<Licenses> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Licenses> create(Ref ref) {
    return licenses(ref);
  }
}

String _$licensesHash() => r'b045edc643de976bc545f2352ad80a231e21e936';

/// The paragraphs of each license of [package].
///
/// Each license is split into paragraphs in a task of its own between
/// frames, so that a long license does not stop the animations.

@ProviderFor(licenseParagraphs)
final licenseParagraphsProvider = LicenseParagraphsFamily._();

/// The paragraphs of each license of [package].
///
/// Each license is split into paragraphs in a task of its own between
/// frames, so that a long license does not stop the animations.

final class LicenseParagraphsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<List<LicenseParagraph>>>,
          List<List<LicenseParagraph>>,
          FutureOr<List<List<LicenseParagraph>>>
        >
    with
        $FutureModifier<List<List<LicenseParagraph>>>,
        $FutureProvider<List<List<LicenseParagraph>>> {
  /// The paragraphs of each license of [package].
  ///
  /// Each license is split into paragraphs in a task of its own between
  /// frames, so that a long license does not stop the animations.
  LicenseParagraphsProvider._({
    required LicenseParagraphsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'licenseParagraphsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$licenseParagraphsHash();

  @override
  String toString() {
    return r'licenseParagraphsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<List<LicenseParagraph>>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<List<LicenseParagraph>>> create(Ref ref) {
    final argument = this.argument as String;
    return licenseParagraphs(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LicenseParagraphsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$licenseParagraphsHash() => r'ea43a6c89015438848fa50db0673183efed03031';

/// The paragraphs of each license of [package].
///
/// Each license is split into paragraphs in a task of its own between
/// frames, so that a long license does not stop the animations.

final class LicenseParagraphsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<List<LicenseParagraph>>>,
          String
        > {
  LicenseParagraphsFamily._()
    : super(
        retry: null,
        name: r'licenseParagraphsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The paragraphs of each license of [package].
  ///
  /// Each license is split into paragraphs in a task of its own between
  /// frames, so that a long license does not stop the animations.

  LicenseParagraphsProvider call(String package) =>
      LicenseParagraphsProvider._(argument: package, from: this);

  @override
  String toString() => r'licenseParagraphsProvider';
}
