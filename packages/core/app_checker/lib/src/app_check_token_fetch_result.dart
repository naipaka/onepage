/// The result of fetching an App Check token with `AppChecker.fetchToken`.
sealed class AppCheckTokenFetchResult {
  /// Creates a result that took [elapsed] to fetch.
  const new({required this.elapsed});

  /// The time the fetch took.
  final Duration elapsed;
}

/// A result whose token was fetched.
final class AppCheckTokenFetchSucceeded extends AppCheckTokenFetchResult {
  /// Creates a result whose token was fetched in [elapsed].
  const new({required super.elapsed});
}

/// A result whose fetch failed with [error].
final class AppCheckTokenFetchFailed extends AppCheckTokenFetchResult {
  /// Creates a result whose fetch failed with [error] after [elapsed].
  const new({
    required super.elapsed,
    required this.error,
    required this.stackTrace,
  });

  /// The error the fetch threw.
  final Exception error;

  /// The stack trace of [error].
  final StackTrace stackTrace;
}
