import 'package:flutter_test/flutter_test.dart';
import 'package:store_review/src/messages.g.dart';
import 'package:store_review/store_review.dart';

class _FakeNativeInteropApi implements StoreReviewHostApiForNativeInterop {
  new({required this.started});

  final bool started;
  int calls = 0;

  @override
  Future<bool> requestReview() async {
    calls++;
    return started;
  }
}

void main() {
  group('StoreReview', () {
    test('does not look up the platform API when it is created', () {
      expect(StoreReview.new, returnsNormally);
    });

    test('returns true when the review flow starts', () async {
      final nativeInteropApi = _FakeNativeInteropApi(started: true);
      final storeReview = StoreReview.forTesting(
        StoreReviewHostApi(nativeInteropApi: nativeInteropApi),
      );

      expect(await storeReview.requestReview(), isTrue);
      expect(nativeInteropApi.calls, 1);
    });

    test('returns false when the review flow does not start', () async {
      final nativeInteropApi = _FakeNativeInteropApi(started: false);
      final storeReview = StoreReview.forTesting(
        StoreReviewHostApi(nativeInteropApi: nativeInteropApi),
      );

      expect(await storeReview.requestReview(), isFalse);
    });
  });
}
