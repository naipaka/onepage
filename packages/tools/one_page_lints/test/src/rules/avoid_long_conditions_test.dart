import 'package:one_page_lints/src/rules/avoid_long_conditions.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidLongConditionsTest);
  });
}

@reflectiveTest
class AvoidLongConditionsTest extends RuleTestBase {
  @override
  void setUp() {
    rule = AvoidLongConditions();
    super.setUp();
  }

  Future<void> test_ifWithThreeOperators() async {
    const code = '''
void f(bool a, bool b, bool c, bool d) {
  if (a && b && c && d) {}
}
''';
    await assertLintsOn(code, ['a && b && c && d']);
  }

  Future<void> test_ifWithOperatorsInParentheses() async {
    const code = '''
void f(bool a, bool b, bool c, bool d) {
  if (a && (b || c) && d) {}
}
''';
    await assertLintsOn(code, ['a && (b || c) && d']);
  }

  Future<void> test_ifMixingOperators() async {
    const code = '''
void f(bool a, bool b, bool c) {
  if (a && b || c) {}
}
''';
    await assertLintsOn(code, ['a && b || c']);
  }

  Future<void> test_ifMixingOperatorsOnTheRight() async {
    const code = '''
void f(bool a, bool b, bool c) {
  if (a || b && c) {}
}
''';
    await assertLintsOn(code, ['a || b && c']);
  }

  Future<void> test_collectionIf() async {
    const code = '''
List<int> f(bool a, bool b, bool c) => [if (a || b || c || a) 1];
''';
    await assertLintsOn(code, ['a || b || c || a']);
  }

  Future<void> test_whenGuardOfIfCase() async {
    const code = '''
void f(Object o, bool a, bool b) {
  if (o case int() when a && b || a) {}
}
''';
    await assertLintsOn(code, ['a && b || a']);
  }

  Future<void> test_whenGuardOfSwitch() async {
    const code = '''
int f(Object o, bool a, bool b, bool c) => switch (o) {
  int() when a && b && c && a => 1,
  _ => 0,
};
''';
    await assertLintsOn(code, ['a && b && c && a']);
  }

  Future<void> test_twoOperators() async {
    await assertNoDiagnostics('''
void f(bool a, bool b, bool c) {
  if (a && b && c) {}
}
''');
  }

  Future<void> test_mixedWithParentheses() async {
    await assertNoDiagnostics('''
void f(bool a, bool b, bool c) {
  if ((a && b) || c) {}
}
''');
  }

  Future<void> test_operatorsInFunction() async {
    await assertNoDiagnostics('''
bool any(bool Function(int e) test) => test(0);

void f(bool a) {
  if (a && any((e) => e > 0 && e < 9 && e != 5 && e != 3)) {}
}
''');
  }

  Future<void> test_otherCondition() async {
    await assertNoDiagnostics('''
void f(bool a, bool b, bool c, bool d) {
  while (a && b && c && d) {}
}
''');
  }
}
