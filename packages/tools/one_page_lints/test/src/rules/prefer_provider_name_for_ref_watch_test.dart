import 'package:one_page_lints/src/rules/prefer_provider_name_for_ref_watch.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferProviderNameForRefWatchTest);
  });
}

@reflectiveTest
class PreferProviderNameForRefWatchTest extends RuleTestBase {
  @override
  void setUp() {
    rule = PreferProviderNameForRefWatch();
    super.setUp();
    addRiverpod();
  }

  static const _providers = '''
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);
final _secretProvider = Provider((ref) => 0);
final counterProvider = NotifierProvider<Counter, int>(Counter.new);
final diariesProvider = ProviderFamily<int, String>();

class Counter extends Notifier<int> {
  @override
  int build() => 0;
}
''';

  Future<void> test_otherName() async {
    const code =
        '''
$_providers
int doubled(Ref ref) {
  final value = ref.watch(countProvider);
  return value * 2;
}
''';
    await assertDiagnostics(code, [
      lint(
        code.indexOf('value ='),
        'value'.length,
        correctionContains: "'count'",
      ),
    ]);
  }

  Future<void> test_otherNameForNotifier() async {
    const code =
        '''
$_providers
int doubled(Ref ref) {
  final notifier = ref.watch(counterProvider.notifier);
  return notifier.state * 2;
}
''';
    await assertDiagnostics(code, [
      lint(
        code.indexOf('notifier ='),
        'notifier'.length,
        correctionContains: "'counterNotifier'",
      ),
    ]);
  }

  Future<void> test_providerNames() async {
    await assertNoDiagnostics('''
$_providers
Future<int> doubled(Ref ref) async {
  final count = ref.watch(countProvider);
  final secret = ref.watch(_secretProvider);
  final counterNotifier = ref.watch(counterProvider.notifier);
  final counter = await ref.watch(counterProvider.future);
  final diaries = ref.watch(diariesProvider('2026-11'));
  return count + secret + counterNotifier.state + counter + diaries;
}
''');
  }

  Future<void> test_futureOfProviderWithArguments() async {
    const code =
        '''
$_providers
Future<int> doubled(Ref ref) async {
  final value = await ref.watch(diariesProvider('2026-11').future);
  return value * 2;
}
''';
    await assertDiagnostics(code, [
      lint(
        code.indexOf('value ='),
        'value'.length,
        correctionContains: "'diaries'",
      ),
    ]);
  }

  Future<void> test_providerWithImportPrefix() async {
    newFile('$testPackageLibPath/counter.dart', '''
import 'package:flutter_riverpod/flutter_riverpod.dart';

final countProvider = Provider((ref) => 0);
final counterProvider = NotifierProvider<Counter, int>(Counter.new);
final diariesProvider = ProviderFamily<int, String>();

class Counter extends Notifier<int> {
  @override
  int build() => 0;
}
''');
    const code = '''
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'counter.dart' as counter;

int doubled(Ref ref) {
  final value = ref.watch(counter.countProvider);
  final notifier = ref.watch(counter.counterProvider.notifier);
  final diariesOfMonth = ref.watch(counter.diariesProvider('2026-11'));
  return value * 2 + notifier.state + diariesOfMonth;
}
''';
    await assertDiagnostics(code, [
      lint(
        code.indexOf('value ='),
        'value'.length,
        correctionContains: "'count'",
      ),
      lint(
        code.indexOf('notifier ='),
        'notifier'.length,
        correctionContains: "'counterNotifier'",
      ),
      lint(
        code.indexOf('diariesOfMonth ='),
        'diariesOfMonth'.length,
        correctionContains: "'diaries'",
      ),
    ]);
  }

  Future<void> test_select() async {
    await assertNoDiagnostics('''
$_providers
int doubled(Ref ref) {
  final isPositive = ref.watch(countProvider.select((count) => count > 0));
  return isPositive ? 2 : 0;
}
''');
  }

  Future<void> test_memberOfValue() async {
    await assertNoDiagnostics('''
$_providers
bool isEven(Ref ref) {
  final even = ref.watch(countProvider).isEven;
  return even;
}
''');
  }

  Future<void> test_providerInVariable() async {
    await assertNoDiagnostics('''
$_providers
int doubled(Ref ref, Provider<int> source) {
  final value = ref.watch(source);
  return value * 2;
}
''');
  }
}
