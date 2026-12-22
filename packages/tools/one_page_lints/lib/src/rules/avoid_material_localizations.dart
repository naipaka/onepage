import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import '../types.dart';

/// {@template one_page_lints.AvoidMaterialLocalizations}
/// Reports `MaterialLocalizations.of` in `lib`.
///
/// The text of the app comes from the slang translation files.
///
/// ```dart
/// MaterialLocalizations.of(context).licensesPageTitle; // LINT
/// context.t.license.title; // OK
/// ```
/// {@endtemplate}
class AvoidMaterialLocalizations extends AnalysisRule {
  /// {@macro one_page_lints.AvoidMaterialLocalizations}
  new() : super(name: code.lowerCaseName, description: code.problemMessage);

  /// The code reported by this rule.
  static const code = LintCode(
    'avoid_material_localizations',
    'The text comes from MaterialLocalizations.',
    correctionMessage:
        'Try adding the text to the translation files, and reading it from '
        'context.t.',
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!context.isInLibDir) {
      return;
    }
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  new(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final element = node.methodName.element;
    if (element is MethodElement &&
        element.name == 'of' &&
        isFlutterClass(element.enclosingElement, 'MaterialLocalizations')) {
      rule.reportAtNode(node);
    }
  }
}
