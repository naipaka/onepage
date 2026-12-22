import 'package:one_page_lints/src/rules/avoid_material_localizations.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidMaterialLocalizationsTest);
  });
}

@reflectiveTest
class AvoidMaterialLocalizationsTest extends RuleTestBase {
  @override
  void setUp() {
    rule = AvoidMaterialLocalizations();
    super.setUp();
  }

  Future<void> test_of() async {
    const code = '''
import 'package:flutter/material.dart';

String title(BuildContext context) =>
    MaterialLocalizations.of(context).licensesPageTitle;
''';
    await assertLintsOn(code, ['MaterialLocalizations.of(context)']);
  }

  Future<void> test_otherOf() async {
    await assertNoDiagnostics('''
import 'package:flutter/material.dart';

Size size(BuildContext context) => MediaQuery.of(context).size;
''');
  }

  Future<void> test_otherClass() async {
    await assertNoDiagnostics('''
class MaterialLocalizations {
  static String of(Object context) => '';
}

final title = MaterialLocalizations.of(Object());
''');
  }

  Future<void> test_testDirectory() async {
    final path = testDirectoryFile('title_test.dart');
    newFile(path, '''
import 'package:flutter/material.dart';

String title(BuildContext context) =>
    MaterialLocalizations.of(context).licensesPageTitle;
''');
    await assertNoDiagnosticsInFile(path);
  }
}
