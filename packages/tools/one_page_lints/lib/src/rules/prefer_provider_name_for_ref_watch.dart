import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../riverpod.dart';

/// {@template one_page_lints.PreferProviderNameForRefWatch}
/// Reports a variable that holds the value of `ref.watch` under a name other
/// than the name of the provider.
///
/// The name drops the `Provider` suffix, and the variable for `.notifier` ends
/// with `Notifier`. A variable for `select`, and one that holds a member of
/// the watched value, are named by their meaning instead.
///
/// ```dart
/// final asyncResult = ref.watch(diarySearchProvider); // LINT
///
/// final diarySearch = ref.watch(diarySearchProvider); // OK
/// final diarySearchNotifier = ref.watch(diarySearchProvider.notifier); // OK
/// ```
/// {@endtemplate}
class PreferProviderNameForRefWatch extends AnalysisRule {
  /// {@macro one_page_lints.PreferProviderNameForRefWatch}
  new() : super(name: code.lowerCaseName, description: code.problemMessage);

  /// The code reported by this rule.
  static const code = LintCode(
    'prefer_provider_name_for_ref_watch',
    "The variable isn't named after the provider it watches.",
    correctionMessage: "Try naming it '{0}'.",
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addVariableDeclaration(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  new(this.rule);

  final AnalysisRule rule;

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final watch = switch (node.initializer) {
      AwaitExpression(:final MethodInvocation expression) => expression,
      final MethodInvocation invocation => invocation,
      _ => null,
    };
    if (watch == null || !isRefCall(watch, 'watch')) {
      return;
    }
    final provider = watch.argumentList.arguments.firstOrNull;
    if (provider == null) {
      return;
    }
    final name = providerName(provider.argumentExpression);
    if (name != null && node.name.lexeme != name) {
      rule.reportAtToken(node.name, arguments: [name]);
    }
  }
}
