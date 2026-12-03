import 'package:fake_async/fake_async.dart';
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

    test('waits for the delay before the work', () {
      fakeAsync((async) {
        final container = createContainer();
        final subscription = container.listen(debounced, (_, _) {});
        addTearDown(subscription.close);

        async.elapse(delay - const Duration(microseconds: 1));
        expect(worked, isEmpty);

        async.elapse(const Duration(microseconds: 1));
        expect(worked, ['a']);
      });
    });

    test('runs the work of the last change only', () {
      fakeAsync((async) {
        final container = createContainer();
        final subscription = container.listen(debounced, (_, _) {});
        addTearDown(subscription.close);

        container.read(term.notifier).changeToB();
        async.elapse(delay * 2);

        expect(worked, ['b']);
      });
    });
  });
}

class _Term extends Notifier<String> {
  @override
  String build() => 'a';

  void changeToB() => state = 'b';
}
