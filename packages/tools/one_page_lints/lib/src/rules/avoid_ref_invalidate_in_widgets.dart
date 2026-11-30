import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../riverpod.dart';

/// {@template one_page_lints.AvoidRefInvalidateInWidgets}
/// Reports `ref.invalidate` in a widget, and `invalidate` of a
/// `ProviderContainer` in a widget or its state.
///
/// The method of a Notifier that makes a provider stale invalidates it, and a
/// retry is a method of the Notifier, such as one that calls
/// `ref.invalidateSelf()`.
///
/// ```dart
/// onPressed: () => ref.invalidate(diarySearchProvider), // LINT
///
/// onPressed: diarySearchNotifier.retry, // OK
/// ```
/// {@endtemplate}
class AvoidRefInvalidateInWidgets extends AnalysisRule {
  /// {@macro one_page_lints.AvoidRefInvalidateInWidgets}
  new() : super(name: code.lowerCaseName, description: code.problemMessage);

  /// The code reported by this rule.
  static const code = LintCode(
    'avoid_ref_invalidate_in_widgets',
    'A widget invalidates a provider.',
    correctionMessage:
        'Try invalidating it in the method of a Notifier that makes it stale, '
        'or in a method of its Notifier that retries.',
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  new(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (isWidgetRefCall(node, 'invalidate')) {
      rule.reportAtNode(node);
    }
  }
}
