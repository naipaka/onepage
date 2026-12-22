import 'package:one_page_lints/src/rules/avoid_for_in_scrollable_children.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidForInScrollableChildrenTest);
  });
}

@reflectiveTest
class AvoidForInScrollableChildrenTest extends RuleTestBase {
  @override
  void setUp() {
    rule = AvoidForInScrollableChildren();
    super.setUp();
  }

  Future<void> test_forInListView() async {
    const code = '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [for (final name in names) Text(name)],
);
''';
    await assertLintsOn(code, ['ListView']);
  }

  Future<void> test_forWithFixedRow() async {
    const code = '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [
    const Text('a'),
    for (final name in names) Text(name),
  ],
);
''';
    await assertLintsOn(code, ['ListView']);
  }

  Future<void> test_spreadOfMap() async {
    const code = '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [...names.map((name) => Text(name))],
);
''';
    await assertLintsOn(code, ['ListView']);
  }

  Future<void> test_spreadOfMapToList() async {
    const code = '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [...names.map((name) => Text(name)).toList()],
);
''';
    await assertLintsOn(code, ['ListView']);
  }

  Future<void> test_mapToList() async {
    const code = '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: names.map((name) => Text(name)).toList(),
);
''';
    await assertLintsOn(code, ['ListView']);
  }

  Future<void> test_forInIf() async {
    const code = '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [
    if (names.length > 1)
      for (final name in names) Text(name),
  ],
);
''';
    await assertLintsOn(code, ['ListView']);
  }

  Future<void> test_forInElse() async {
    const code = '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [
    if (names.isEmpty)
      const Text('a')
    else
      for (final name in names) Text(name),
  ],
);
''';
    await assertLintsOn(code, ['ListView']);
  }

  Future<void> test_forInSpreadList() async {
    const code = '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [
    ...[for (final name in names) Text(name)],
  ],
);
''';
    await assertLintsOn(code, ['ListView']);
  }

  Future<void> test_sliverList() async {
    const code = '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SliverList.list(
  children: [for (final name in names) Text(name)],
);
''';
    await assertLintsOn(code, ['SliverList.list']);
  }

  Future<void> test_columnInScrollView() async {
    const code = '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SingleChildScrollView(
  child: Column(
    children: [for (final name in names) Text(name)],
  ),
);
''';
    await assertLintsOn(code, ['Column']);
  }

  Future<void> test_columnInNestedWidget() async {
    const code = '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SingleChildScrollView(
  child: Center(child: Column(
    children: [for (final name in names) Text(name)],
  )),
);
''';
    await assertLintsOn(code, ['Column']);
  }

  Future<void> test_columnInBuilder() async {
    const code = '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SingleChildScrollView(
  child: Builder(builder: (context) => Column(
    children: [for (final name in names) Text(name)],
  )),
);
''';
    await assertLintsOn(code, ['Column']);
  }

  Future<void> test_columnInHorizontalScrollView() async {
    await assertNoDiagnostics('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  child: Column(
    children: [for (final name in names) Text(name)],
  ),
);
''');
  }

  Future<void> test_columnInEventHandler() async {
    await assertNoDiagnostics('''
import 'package:flutter/widgets.dart';

class Button extends StatelessWidget {
  const Button({super.key, required void Function() onPressed});
}

void show(Widget widget) {}

Widget list(List<String> names) => SingleChildScrollView(
  child: Button(
    onPressed: () => show(Column(
    children: [for (final name in names) Text(name)],
  )),
  ),
);
''');
  }

  Future<void> test_columnWithoutScrollView() async {
    await assertNoDiagnostics('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => Column(
    children: [for (final name in names) Text(name)],
  );
''');
  }

  Future<void> test_rowInScrollView() async {
    await assertNoDiagnostics('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SingleChildScrollView(
  child: Row(children: [for (final name in names) Text(name)]),
);
''');
  }

  Future<void> test_childrenOneByOne() async {
    await assertNoDiagnostics('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [
    const Text('a'),
    if (names.isEmpty) const Text('b') else ...[const Text('c')],
  ],
);
''');
  }

  Future<void> test_spreadOfVariable() async {
    await assertNoDiagnostics('''
import 'package:flutter/widgets.dart';

Widget list(List<Widget> rows) => ListView(children: [...rows]);
''');
  }

  Future<void> test_mapOfOtherClass() async {
    await assertNoDiagnostics('''
import 'package:flutter/widgets.dart';

class Rows {
  List<Widget> map(Object create) => const [];
}

Widget list(Rows rows) => ListView(children: rows.map(Object()));
''');
  }

  Future<void> test_withoutChildren() async {
    await assertNoDiagnostics('''
import 'package:flutter/widgets.dart';

final widget = ListView();
''');
  }
}
