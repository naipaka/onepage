import 'package:one_page_lints/src/rules/prefer_ref_read_in_getters.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferRefReadInGettersTest);
  });
}

@reflectiveTest
class PreferRefReadInGettersTest extends RuleTestBase {
  @override
  void setUp() {
    rule = PreferRefReadInGetters();
    super.setUp();
    addRiverpod();
  }

  static const _providers = '''
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);
final counterProvider = NotifierProvider<Counter, int>(Counter.new);
final diariesProvider = ProviderFamily<int, String>();

class Counter extends Notifier<int> {
  @override
  int build() => 0;
}
''';

  Future<void> test_readInMethod() async {
    const code =
        '''
$_providers
class Doubler extends Notifier<int> {
  @override
  int build() => 0;

  void update() {
    state = ref.read(countProvider) * 2;
  }
}
''';
    await assertLintsOn(code, ['ref.read(countProvider)']);
  }

  Future<void> test_getters() async {
    await assertNoDiagnostics('''
$_providers
class Doubler extends Notifier<int> {
  @override
  int build() => 0;

  int get _count => ref.read(countProvider);

  Counter get _counterNotifier => ref.read(counterProvider.notifier);

  Future<int> get _counter => ref.read(counterProvider.future);

  int _diariesIn(String month) => ref.read(diariesProvider(month));

  void update() {
    state = _count + _counterNotifier.state + _diariesIn('2026-11');
    _counter.then(print);
  }
}
''');
  }

  Future<void> test_getterWithOtherName() async {
    const code =
        '''
$_providers
class Doubler extends Notifier<int> {
  @override
  int build() => 0;

  int get _value => ref.read(countProvider);

  void update() => state = _value * 2;
}
''';
    await assertLintsOn(code, ['ref.read(countProvider)']);
  }

  Future<void> test_getterThatDoesMore() async {
    const code =
        '''
$_providers
class Doubler extends Notifier<int> {
  @override
  int build() => 0;

  int get _count => ref.read(countProvider) * 2;

  void update() => state = _count;
}
''';
    await assertLintsOn(code, ['ref.read(countProvider)']);
  }

  Future<void> test_methodForProviderWithoutArguments() async {
    const code =
        '''
$_providers
class Doubler extends Notifier<int> {
  @override
  int build() => 0;

  int _countNow() => ref.read(countProvider);

  void update() => state = _countNow();
}
''';
    await assertLintsOn(code, ['ref.read(countProvider)']);
  }

  Future<void> test_readInFunctionalProvider() async {
    await assertNoDiagnostics('''
$_providers
int doubled(Ref ref) => ref.read(countProvider) * 2;
''');
  }
}
