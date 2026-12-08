import 'package:app_checker/app_checker.dart';
import 'package:tracker/tracker.dart';

/// Fetches an App Check token with [appChecker] and records the result with
/// [tracker].
///
/// Sends the result and the time the fetch took as the `app_check_token`
/// event, and records the error when the fetch fails.
Future<void> recordAppCheckToken(AppChecker appChecker, Tracker tracker) async {
  final result = await appChecker.fetchToken();
  if (result case AppCheckTokenFetchFailed(:final error, :final stackTrace)) {
    await tracker.recordError(error, stackTrace);
  }
  await tracker.logEvent(
    'app_check_token',
    parameters: {
      'result': switch (result) {
        AppCheckTokenFetchSucceeded() => 'success',
        AppCheckTokenFetchFailed() => 'failure',
      },
      'duration_ms': result.elapsed.inMilliseconds,
    },
  );
}
