import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_reviewer/in_app_reviewer.dart';
import 'package:mocktail/mocktail.dart';

import '../utils/mock.dart';

void main() {
  group('InAppReviewer', () {
    late MockPrefsClient prefsClient;
    late MockStoreReview storeReview;

    setUp(() {
      prefsClient = MockPrefsClient();
      storeReview = MockStoreReview();
      when(
        () => prefsClient.setLastInAppReviewShownAt(
          timestamp: any(named: 'timestamp'),
        ),
      ).thenAnswer((_) async => true);
    });

    InAppReviewer createReviewer({bool isEligible = true}) {
      return InAppReviewer(
        isEligible: isEligible,
        prefsClient: prefsClient,
        storeReview: storeReview,
      );
    }

    group('shouldShowReviewPrompt', () {
      test('returns true when the review was never asked for', () {
        when(() => prefsClient.lastInAppReviewShownAt).thenReturn(null);

        expect(createReviewer().shouldShowReviewPrompt(), isTrue);
      });

      test('returns false in the cooldown period', () {
        when(
          () => prefsClient.lastInAppReviewShownAt,
        ).thenReturn(DateTime(2024).millisecondsSinceEpoch);

        withClock(Clock.fixed(DateTime(2024, 1, 31)), () {
          expect(createReviewer().shouldShowReviewPrompt(), isFalse);
        });
      });

      test('returns true after the cooldown period', () {
        when(
          () => prefsClient.lastInAppReviewShownAt,
        ).thenReturn(DateTime(2024).millisecondsSinceEpoch);

        withClock(Clock.fixed(DateTime(2024, 7)), () {
          expect(createReviewer().shouldShowReviewPrompt(), isTrue);
        });
      });

      test('returns false when the user is not eligible', () {
        when(() => prefsClient.lastInAppReviewShownAt).thenReturn(null);

        expect(
          createReviewer(isEligible: false).shouldShowReviewPrompt(),
          isFalse,
        );
      });
    });

    group('requestReview', () {
      test('records the time when the review flow starts', () async {
        when(() => storeReview.requestReview()).thenAnswer((_) async => true);

        await withClock(Clock.fixed(DateTime(2024, 6)), () async {
          await createReviewer().requestReview();
        });

        verify(
          () => prefsClient.setLastInAppReviewShownAt(
            timestamp: DateTime(2024, 6).millisecondsSinceEpoch,
          ),
        ).called(1);
      });

      test(
        'does not record the time when the review flow does not start',
        () async {
          when(
            () => storeReview.requestReview(),
          ).thenAnswer((_) async => false);

          await createReviewer().requestReview();

          verifyNever(
            () => prefsClient.setLastInAppReviewShownAt(
              timestamp: any(named: 'timestamp'),
            ),
          );
        },
      );
    });

    group('checkAndShowReviewIfEligible', () {
      test('asks for a review when the prompt should be shown', () async {
        when(() => prefsClient.lastInAppReviewShownAt).thenReturn(null);
        when(() => storeReview.requestReview()).thenAnswer((_) async => true);

        await createReviewer().checkAndShowReviewIfEligible();

        verify(() => storeReview.requestReview()).called(1);
      });

      test('does not ask for a review when the user is not eligible', () async {
        when(() => prefsClient.lastInAppReviewShownAt).thenReturn(null);

        await createReviewer(isEligible: false).checkAndShowReviewIfEligible();

        verifyNever(() => storeReview.requestReview());
      });
    });
  });
}
