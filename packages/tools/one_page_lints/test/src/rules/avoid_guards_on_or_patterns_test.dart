import 'package:one_page_lints/src/rules/avoid_guards_on_or_patterns.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidGuardsOnOrPatternsTest);
  });
}

@reflectiveTest
class AvoidGuardsOnOrPatternsTest extends RuleTestBase {
  @override
  void setUp() {
    rule = AvoidGuardsOnOrPatterns();
    super.setUp();
  }

  Future<void> test_ifCase() async {
    const code = '''
void f(Object o, bool a) {
  if (o case int() || double() when a) {}
}
''';
    await assertLintsOn(code, ['when a']);
  }

  Future<void> test_parenthesized() async {
    const code = '''
void f(Object o, bool a) {
  if (o case ((int() || double())) when a) {}
}
''';
    await assertLintsOn(code, ['when a']);
  }

  Future<void> test_switchExpression() async {
    const code = '''
int f(Object o, bool a) => switch (o) {
  int() || double() when a => 1,
  _ => 0,
};
''';
    await assertLintsOn(code, ['when a']);
  }

  Future<void> test_switchStatement() async {
    const code = '''
void f(Object o, bool a) {
  switch (o) {
    case int() || double() when a:
      break;
  }
}
''';
    await assertLintsOn(code, ['when a']);
  }

  Future<void> test_orPatternWithoutGuard() async {
    await assertNoDiagnostics('''
void f(Object o) {
  if (o case int() || double()) {}
}
''');
  }

  Future<void> test_guardWithoutOrPattern() async {
    await assertNoDiagnostics('''
void f(Object o, bool a) {
  if (o case int() when a) {}
}
''');
  }

  Future<void> test_orPatternInsideOtherPattern() async {
    await assertNoDiagnostics('''
void f(Object o, bool a) {
  if (o case [int() || double()] when a) {}
}
''');
  }
}
