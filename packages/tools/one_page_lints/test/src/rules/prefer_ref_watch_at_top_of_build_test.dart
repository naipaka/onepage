import 'package:one_page_lints/src/rules/prefer_ref_watch_at_top_of_build.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferRefWatchAtTopOfBuildTest);
  });
}

@reflectiveTest
class PreferRefWatchAtTopOfBuildTest extends RuleTestBase {
  @override
  void setUp() {
    rule = PreferRefWatchAtTopOfBuild();
    super.setUp();
    addRiverpod();
  }

  static const _providers = '''
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);
final nameProvider = Provider((ref) => '');
final counterProvider = NotifierProvider<Counter, int>(Counter.new);

int useCounter() => 0;

Widget? emptyWidget() => null;

class Counter extends Notifier<int> {
  @override
  int build() => 0;
}
''';

  Future<void> test_watchAtTop() async {
    await assertNoDiagnostics('''
$_providers
class CountText extends ConsumerWidget {
  const CountText({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(countProvider);
    final counterNotifier = ref.watch(counterProvider.notifier);
    final length = ref.watch(nameProvider).length;
    ref.listen(countProvider, (previous, next) {});
    final counter = useCounter();
    print(counterNotifier);
    return Text('\$count \$length \$counter');
  }
}
''');
  }

  Future<void> test_watchAfterOtherStatement() async {
    const code =
        '''
$_providers
class CountText extends ConsumerWidget {
  const CountText({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    print('build');
    final count = ref.watch(countProvider);
    return Text('\$count');
  }
}
''';
    await assertLintsOn(code, ['ref.watch(countProvider)']);
  }

  Future<void> test_watchAfterHook() async {
    const code =
        '''
$_providers
class CountText extends ConsumerWidget {
  const CountText({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counter = useCounter();
    final count = ref.watch(countProvider);
    return Text('\$count \$counter');
  }
}
''';
    await assertLintsOn(code, ['ref.watch(countProvider)']);
  }

  Future<void> test_watchInExpression() async {
    const code =
        '''
$_providers
class CountText extends ConsumerWidget {
  const CountText({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text('\${ref.watch(countProvider)}');
  }
}
''';
    await assertLintsOn(code, ['ref.watch(countProvider)']);
  }

  Future<void> test_watchInCondition() async {
    const code =
        '''
$_providers
class CountText extends ConsumerWidget {
  const CountText({super.key, required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (visible) {
      final count = ref.watch(countProvider);
      return Text('\$count');
    }
    return const Text('');
  }
}
''';
    await assertLintsOn(code, ['ref.watch(countProvider)']);
  }

  Future<void> test_watchInCallback() async {
    const code =
        '''
$_providers
class CountText extends ConsumerWidget {
  const CountText({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void show() {
      final count = ref.watch(countProvider);
      print(count);
    }
    show();
    return const Text('');
  }
}
''';
    await assertLintsOn(code, ['ref.watch(countProvider)']);
  }

  Future<void> test_watchInNotifierMethod() async {
    const code =
        '''
$_providers
class Doubler extends Notifier<int> {
  @override
  int build() => 0;

  int twice() {
    final count = ref.watch(countProvider);
    return count * 2;
  }
}
''';
    await assertLintsOn(code, ['ref.watch(countProvider)']);
  }

  Future<void> test_watchAtTopOfNotifierBuild() async {
    await assertNoDiagnostics('''
$_providers
class Doubler extends Notifier<int> {
  @override
  int build() {
    final count = ref.watch(countProvider);
    return count * 2;
  }
}
''');
  }

  Future<void> test_watchInFunctionalProvider() async {
    await assertNoDiagnostics('''
$_providers
int doubled(Ref ref) {
  final count = ref.watch(countProvider);
  return count * 2;
}

int count(Ref ref) => ref.watch(countProvider);

int nameLength(Ref ref) {
  return ref.watch(nameProvider).length;
}
''');
  }

  Future<void> test_watchInExpressionOfFunctionalProvider() async {
    const code =
        '''
$_providers
int doubled(Ref ref) {
  print('doubled');
  return ref.watch(countProvider) * 2;
}
''';
    await assertLintsOn(code, ['ref.watch(countProvider)']);
  }

  Future<void> test_watchInConsumerBuilder() async {
    await assertNoDiagnostics('''
$_providers
class CountText extends StatelessWidget {
  const CountText({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        final count = ref.watch(countProvider);
        return Text('\$count');
      },
    );
  }
}
''');
  }

  Future<void> test_readInFunctionalProvider() async {
    const code =
        '''
$_providers
int doubled(Ref ref) {
  final count = ref.watch(countProvider);
  return count * ref.read(countProvider);
}
''';
    await assertDiagnostics(code, [
      lint(
        code.indexOf('ref.read(countProvider)'),
        'ref.read(countProvider)'.length,
        messageContainsAll: ['functional provider'],
      ),
    ]);
  }

  Future<void> test_listenAfterHook() async {
    const code =
        '''
$_providers
class CountText extends ConsumerWidget {
  const CountText({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counter = useCounter();
    ref.listen(countProvider, (previous, next) {});
    return Text('\$counter');
  }
}
''';
    await assertDiagnostics(code, [
      lint(
        code.indexOf('ref.listen'),
        'ref.listen(countProvider, (previous, next) {});'.length,
        messageContainsAll: ['out of order'],
      ),
    ]);
  }

  Future<void> test_hookAfterOtherStatement() async {
    const code =
        '''
$_providers
class CountText extends ConsumerWidget {
  const CountText({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    print('build');
    final counter = useCounter();
    return Text('\$counter');
  }
}
''';
    await assertDiagnostics(code, [
      lint(
        code.indexOf('final counter = useCounter();'),
        'final counter = useCounter();'.length,
        messageContainsAll: ['out of order'],
      ),
    ]);
  }

  Future<void> test_watchInOtherFunction() async {
    const code =
        '''
$_providers
int count(WidgetRef ref) => ref.watch(countProvider);
''';
    await assertLintsOn(code, ['ref.watch(countProvider)']);
  }
}
