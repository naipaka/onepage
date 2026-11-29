import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider_utils/src/debounce_ref.dart';

import '../util/provider_container.dart';

void main() {
  group('DebounceRef', () {
    const delay = Duration(milliseconds: 50);

    final term = NotifierProvider<_Term, String>(_Term.new);

    /// The terms that the work after the debounce ran for.
    late List<String> worked;

    setUp(() => worked = []);

    final debounced = FutureProvider.autoDispose<void>((ref) async {
      final value = ref.watch(term);
      await ref.debounce(delay);
      if (ref.mounted) {
        worked.add(value);
      }
    });

    test('waits for the delay before the work', () async {
      final container = createContainer();
      final subscription = container.listen(debounced, (_, _) {});
      addTearDown(subscription.close);
      final stopwatch = Stopwatch()..start();

      await container.read(debounced.future);

      expect(worked, ['a']);
      expect(stopwatch.elapsed, greaterThanOrEqualTo(delay));
    });

    test('runs the work of the last change only', () async {
      final container = createContainer();
      final subscription = container.listen(debounced, (_, _) {});
      addTearDown(subscription.close);

      container.read(debounced);
      container.read(term.notifier).changeToB();
      await container.read(debounced.future);
      await Future<void>.delayed(delay);

      expect(worked, ['b']);
    });
  });
}

class _Term extends Notifier<String> {
  @override
  String build() => 'a';

  void changeToB() => state = 'b';
}
