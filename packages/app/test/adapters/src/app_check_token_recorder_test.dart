import 'package:app_checker/app_checker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onepage/adapters/adapters.dart';

import '../../utils/mock.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(StackTrace.empty);
  });

  group('recordAppCheckToken', () {
    late MockAppChecker appChecker;
    late MockTracker tracker;

    setUp(() {
      appChecker = MockAppChecker();
      tracker = MockTracker();
      when(
        () => tracker.logEvent(any(), parameters: any(named: 'parameters')),
      ).thenAnswer((_) async {});
      when(() => tracker.recordError(any(), any())).thenAnswer((_) async {});
    });

    test(
      'Logs a success event without an error when a token is fetched',
      () async {
        when(appChecker.fetchToken).thenAnswer(
          (_) async => const AppCheckTokenFetchSucceeded(
            elapsed: Duration(milliseconds: 120),
          ),
        );

        await recordAppCheckToken(appChecker, tracker);

        verify(
          () => tracker.logEvent(
            'app_check_token',
            parameters: {'result': 'success', 'duration_ms': 120},
          ),
        ).called(1);
        verifyNever(() => tracker.recordError(any(), any()));
      },
    );

    test(
      'Records the error and logs a failure event when fetching fails',
      () async {
        final error = Exception('App attestation failed');
        final stackTrace = StackTrace.current;
        when(appChecker.fetchToken).thenAnswer(
          (_) async => AppCheckTokenFetchFailed(
            elapsed: const Duration(milliseconds: 340),
            error: error,
            stackTrace: stackTrace,
          ),
        );

        await recordAppCheckToken(appChecker, tracker);

        verify(() => tracker.recordError(error, stackTrace)).called(1);
        verify(
          () => tracker.logEvent(
            'app_check_token',
            parameters: {'result': 'failure', 'duration_ms': 340},
          ),
        ).called(1);
      },
    );
  });
}
