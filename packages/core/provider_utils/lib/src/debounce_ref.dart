import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides a debounce for the work of a provider.
extension DebounceRef on Ref {
  /// Waits for [delay], so that only the last of the quick changes that
  /// rebuild this provider runs the work after the wait.
  ///
  /// A rebuild or a disposal during the wait unmounts this [Ref], so check
  /// [Ref.mounted] after the wait before doing the work.
  Future<void> debounce(Duration delay) => Future<void>.delayed(delay);
}
