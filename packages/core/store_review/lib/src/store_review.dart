import 'package:meta/meta.dart';

import 'messages.g.dart';

/// {@template store_review.StoreReview}
/// Asks the user to review the app with the review dialog of the store:
/// Google Play on Android and the App Store on iOS.
/// {@endtemplate}
class StoreReview {
  /// {@macro store_review.StoreReview}
  new() : _hostApiForTesting = null;

  /// Creates a [StoreReview] that calls [hostApi] instead of the platform.
  @visibleForTesting
  new forTesting(StoreReviewHostApi hostApi) : _hostApiForTesting = hostApi;

  final StoreReviewHostApi? _hostApiForTesting;

  late final StoreReviewHostApi _hostApi =
      _hostApiForTesting ?? StoreReviewHostApi.createWithNativeInteropApi();

  /// Starts the review flow of the store, and returns whether it started.
  ///
  /// The flow does not start when the store is not available, such as on
  /// Android without Google Play. When it starts, the store decides whether to
  /// show the dialog, and the result does not tell whether it was shown.
  Future<bool> requestReview() => _hostApi.requestReview();
}
