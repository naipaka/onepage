import 'package:one_page_lints/src/rules/avoid_ref_invalidate_in_widgets.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidRefInvalidateInWidgetsTest);
  });
}

@reflectiveTest
class AvoidRefInvalidateInWidgetsTest extends RuleTestBase {
  @override
  void setUp() {
    rule = AvoidRefInvalidateInWidgets();
    super.setUp();
    addRiverpod();
  }

  Future<void> test_invalidateInCallback() async {
    const code = '''
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);

class Counter extends ConsumerWidget {
  const Counter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void retry() => ref.invalidate(countProvider);
    retry();
    return const Text('');
  }
}
''';
    await assertLintsOn(code, ['ref.invalidate(countProvider)']);
  }

  Future<void> test_invalidateOfContainerInWidget() async {
    const code = '''
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);

class Counter extends StatelessWidget {
  const Counter({super.key});

  @override
  Widget build(BuildContext context) {
    ProviderScope.containerOf(context).invalidate(countProvider);
    return const Text('');
  }
}
''';
    await assertLintsOn(code, [
      'ProviderScope.containerOf(context).invalidate(countProvider)',
    ]);
  }

  Future<void> test_invalidateInNotifier() async {
    await assertNoDiagnostics('''
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);

class Counter extends Notifier<int> {
  @override
  int build() => 0;

  void reset() => ref.invalidate(countProvider);

  void retry() => ref.invalidateSelf();
}
''');
  }

  Future<void> test_invalidateOfContainerOutsideWidget() async {
    await assertNoDiagnostics('''
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);

void reset(ProviderContainer container) => container.invalidate(countProvider);
''');
  }
}
