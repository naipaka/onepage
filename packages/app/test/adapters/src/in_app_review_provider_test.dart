import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onepage/adapters/adapters.dart';
import 'package:provider_utils/provider_utils.dart';
import 'package:store_review/store_review.dart';

import '../../utils/mock.dart';

void main() {
  group('storeReviewProvider', () {
    test('provides a StoreReview', () {
      final container = ProviderContainer(retry: noRetry);
      addTearDown(container.dispose);

      expect(container.read(storeReviewProvider), isA<StoreReview>());
    });
  });

  group('inAppReviewerProvider', () {
    Future<bool> shouldShowReviewPrompt({required bool isEligible}) async {
      final prefsClient = MockPrefsClient();
      when(() => prefsClient.lastInAppReviewShownAt).thenReturn(null);
      final container = ProviderContainer(
        retry: noRetry,
        overrides: [
          isEligibleForInAppReviewProvider.overrideWith(
            (ref) async => isEligible,
          ),
          prefsClientProvider.overrideWithValue(prefsClient),
          storeReviewProvider.overrideWithValue(MockStoreReview()),
        ],
      );
      addTearDown(container.dispose);

      final inAppReviewer = await container.read(inAppReviewerProvider.future);
      return inAppReviewer.shouldShowReviewPrompt();
    }

    test('asks for a review when the user is eligible', () async {
      expect(await shouldShowReviewPrompt(isEligible: true), isTrue);
    });

    test('does not ask for a review when the user is not eligible', () async {
      expect(await shouldShowReviewPrompt(isEligible: false), isFalse);
    });
  });
}
