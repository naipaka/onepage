import 'package:one_page_lints/src/rules/avoid_ref_read_in_widgets.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidRefReadInWidgetsTest);
  });
}

@reflectiveTest
class AvoidRefReadInWidgetsTest extends RuleTestBase {
  @override
  void setUp() {
    rule = AvoidRefReadInWidgets();
    super.setUp();
    addRiverpod();
  }

  Future<void> test_readInCallback() async {
    const code = '''
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);

class Counter extends ConsumerWidget {
  const Counter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void show() => print(ref.read(countProvider));
    show();
    return const Text('');
  }
}
''';
    await assertLintsOn(code, ['ref.read(countProvider)']);
  }

  Future<void> test_readInState() async {
    const code = '''
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);

class Counter extends ConsumerStatefulWidget {
  const Counter({super.key});

  @override
  State<Counter> createState() => _CounterState();
}

class _CounterState extends ConsumerState<Counter> {
  void show() => print(ref.read(countProvider));

  @override
  Widget build(BuildContext context) => const Text('');
}
''';
    await assertLintsOn(code, ['ref.read(countProvider)']);
  }

  Future<void> test_readOfContainerInWidget() async {
    const code = '''
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);

class Counter extends StatelessWidget {
  const Counter({super.key});

  @override
  Widget build(BuildContext context) {
    print(ProviderScope.containerOf(context).read(countProvider));
    return const Text('');
  }
}
''';
    await assertLintsOn(code, [
      'ProviderScope.containerOf(context).read(countProvider)',
    ]);
  }

  Future<void> test_readInExtension() async {
    const code = '''
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);

extension CountRef on WidgetRef {
  int count() => read(countProvider);
}
''';
    await assertLintsOn(code, ['read(countProvider)']);
  }

  Future<void> test_readOfContainerOutsideWidget() async {
    await assertNoDiagnostics('''
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);

int count(ProviderContainer container) => container.read(countProvider);
''');
  }

  Future<void> test_readInNotifier() async {
    await assertNoDiagnostics('''
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);

class Counter extends Notifier<int> {
  @override
  int build() => 0;

  int get _count => ref.read(countProvider);
}
''');
  }

  Future<void> test_watchInWidget() async {
    await assertNoDiagnostics(r'''
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);

class Counter extends ConsumerWidget {
  const Counter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(countProvider);
    return Text('$count');
  }
}
''');
  }
}
