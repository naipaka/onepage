import 'dart:async';

import 'package:clock/clock.dart';
import 'package:prefs_client/prefs_client.dart';
import 'package:store_review/store_review.dart';

/// {@template in_app_reviewer.InAppReviewer}
/// Asks the user to review the app with the review dialog of the store, when
/// the user is eligible and the last request is old enough.
/// {@endtemplate}
class InAppReviewer {
  /// {@macro in_app_reviewer.InAppReviewer}
  ///
  /// `isEligible` tells whether the user's activity is enough to ask for a
  /// review. A review is asked for at most once in `reviewCooldownPeriod`.
  new({
    required this._isEligible,
    required this._prefsClient,
    required this._storeReview,
    this._reviewCooldownPeriod = const Duration(days: 180),
  });

  final bool _isEligible;
  final PrefsClient _prefsClient;
  final StoreReview _storeReview;
  final Duration _reviewCooldownPeriod;

  /// Whether a review should be asked for now.
  ///
  /// Returns `true` when the user is eligible and no review was asked for in
  /// the cooldown period.
  bool shouldShowReviewPrompt() => _isEligible && !_isInCooldownPeriod();

  /// Starts the review flow of the store, and records the time when it
  /// started.
  ///
  /// The time is not recorded when the flow does not start, so the review is
  /// asked for again the next time.
  Future<void> requestReview() async {
    final started = await _storeReview.requestReview();
    if (!started) {
      return;
    }
    final timestamp = clock.now().millisecondsSinceEpoch;
    await _prefsClient.setLastInAppReviewShownAt(timestamp: timestamp);
  }

  /// Starts the review flow of the store when [shouldShowReviewPrompt] returns
  /// `true`.
  Future<void> checkAndShowReviewIfEligible() async {
    if (shouldShowReviewPrompt()) {
      await requestReview();
    }
  }

  bool _isInCooldownPeriod() {
    final lastShownTimestamp = _prefsClient.lastInAppReviewShownAt;
    if (lastShownTimestamp == null) {
      return false;
    }
    final lastShownAt = DateTime.fromMillisecondsSinceEpoch(lastShownTimestamp);
    return clock.now().difference(lastShownAt) < _reviewCooldownPeriod;
  }
}
