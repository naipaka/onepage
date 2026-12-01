import 'package:one_page_lints/src/rules/avoid_chained_calls_in_arguments.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidChainedCallsInArgumentsTest);
  });
}

/// A class whose methods and getter return itself, and an extension on
/// collections of it, for chains in the test code.
const _chain = '''
class C {
  C a() => this;

  C get p => this;
}

extension on Iterable<C> {
  C a() => first;
}

void g(Object value, {Object? named}) {}
''';

@reflectiveTest
class AvoidChainedCallsInArgumentsTest extends RuleTestBase {
  @override
  void setUp() {
    rule = AvoidChainedCallsInArguments();
    super.setUp();
  }

  Future<void> test_threeCalls() async {
    const code =
        '''
$_chain
void f(C c) => g(c.a().a().a());
''';
    await assertLintsOn(code, ['c.a().a().a()']);
  }

  Future<void> test_callWithoutTarget() async {
    const code =
        '''
$_chain
C h() => C();

void f() => g(h().a().a());
''';
    await assertLintsOn(code, ['h().a().a()']);
  }

  Future<void> test_listLiteralAndTwoCalls() async {
    const code =
        '''
$_chain
void f(C c) => g([c].a().a());
''';
    await assertLintsOn(code, ['[c].a().a()']);
  }

  Future<void> test_setLiteralAndTwoCalls() async {
    const code =
        '''
$_chain
void f(C c) => g({c}.a().a());
''';
    await assertLintsOn(code, ['{c}.a().a()']);
  }

  Future<void> test_namedArgument() async {
    const code =
        '''
$_chain
void f(C c) => g(c, named: c.a().a().a());
''';
    await assertLintsOn(code, ['c.a().a().a()']);
  }

  Future<void> test_throughPropertiesAndNullChecks() async {
    const code =
        '''
$_chain
void f(C? c) => g((c!.a().p.a()).p.a());
''';
    await assertLintsOn(code, ['(c!.a().p.a()).p.a()']);
  }

  Future<void> test_constructorOfOtherClass() async {
    const code =
        '''
$_chain
class D {
  D(C c);
}

D f(C c) => D(c.a().a().a());
''';
    await assertLintsOn(code, ['c.a().a().a()']);
  }

  Future<void> test_twoCalls() async {
    await assertNoDiagnostics('''
$_chain
void f(C c) => g(c.a().p.a());
''');
  }

  Future<void> test_mapLiteral() async {
    await assertNoDiagnostics('''
$_chain
extension on Map<C, C> {
  C a() => keys.first;
}

void f(C c) => g({c: c}.a().a());
''');
  }

  Future<void> test_widgetConstructor() async {
    await assertNoDiagnostics('''
import 'package:flutter/widgets.dart';

$_chain
class Label extends StatelessWidget {
  const Label(C c, {super.key});

  @override
  Widget build(BuildContext context) => this;
}

Widget f(C c) => Label(c.a().a().a());
''');
  }
}
