// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: duplicate_ignore, type=lint, implicit_dynamic_parameter, implicit_dynamic_type, implicit_dynamic_method, strict_raw_type

part of 'in_app_review_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provider for in-app review eligibility.
///
/// This provider checks if the user is eligible for review prompts based on
/// diary activity. Returns true if the user has written content on at least
/// 3 different days in the past 6 months.

@ProviderFor(isEligibleForInAppReview)
final isEligibleForInAppReviewProvider = IsEligibleForInAppReviewProvider._();

/// Provider for in-app review eligibility.
///
/// This provider checks if the user is eligible for review prompts based on
/// diary activity. Returns true if the user has written content on at least
/// 3 different days in the past 6 months.

final class IsEligibleForInAppReviewProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Provider for in-app review eligibility.
  ///
  /// This provider checks if the user is eligible for review prompts based on
  /// diary activity. Returns true if the user has written content on at least
  /// 3 different days in the past 6 months.
  IsEligibleForInAppReviewProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isEligibleForInAppReviewProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isEligibleForInAppReviewHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return isEligibleForInAppReview(ref);
  }
}

String _$isEligibleForInAppReviewHash() =>
    r'34d31de858bee2a5bd5835ea5ffc2d697c53609f';

/// Provides the [StoreReview] that starts the review flow of the store.

@ProviderFor(storeReview)
final storeReviewProvider = StoreReviewProvider._();

/// Provides the [StoreReview] that starts the review flow of the store.

final class StoreReviewProvider
    extends $FunctionalProvider<StoreReview, StoreReview, StoreReview>
    with $Provider<StoreReview> {
  /// Provides the [StoreReview] that starts the review flow of the store.
  StoreReviewProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storeReviewProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storeReviewHash();

  @$internal
  @override
  $ProviderElement<StoreReview> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StoreReview create(Ref ref) {
    return storeReview(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StoreReview value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StoreReview>(value),
    );
  }
}

String _$storeReviewHash() => r'31864d6beb66e61ea0793ec50c580d6a4f117b70';

/// Provider for the in-app review prompt functionality.
///
/// This provider creates an InAppReviewer instance with the required
/// dependencies (eligibility status, PrefsClient, and StoreReview) injected.

@ProviderFor(inAppReviewer)
final inAppReviewerProvider = InAppReviewerProvider._();

/// Provider for the in-app review prompt functionality.
///
/// This provider creates an InAppReviewer instance with the required
/// dependencies (eligibility status, PrefsClient, and StoreReview) injected.

final class InAppReviewerProvider
    extends
        $FunctionalProvider<
          AsyncValue<InAppReviewer>,
          InAppReviewer,
          FutureOr<InAppReviewer>
        >
    with $FutureModifier<InAppReviewer>, $FutureProvider<InAppReviewer> {
  /// Provider for the in-app review prompt functionality.
  ///
  /// This provider creates an InAppReviewer instance with the required
  /// dependencies (eligibility status, PrefsClient, and StoreReview) injected.
  InAppReviewerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'inAppReviewerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$inAppReviewerHash();

  @$internal
  @override
  $FutureProviderElement<InAppReviewer> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<InAppReviewer> create(Ref ref) {
    return inAppReviewer(ref);
  }
}

String _$inAppReviewerHash() => r'7c71bc909a8a1a9bcc3bc20b4a4a86df99f5eef3';
