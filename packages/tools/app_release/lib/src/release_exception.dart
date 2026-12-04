/// {@template app_release.ReleaseException}
/// An error that stops a release step, with a message for the person who runs
/// the tool.
/// {@endtemplate}
class ReleaseException implements Exception {
  /// {@macro app_release.ReleaseException}
  const new(this.message);

  /// What went wrong, and what to do about it when the tool knows.
  final String message;

  @override
  String toString() => message;
}
