import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../riverpod.dart';

/// {@template one_page_lints.AvoidRefReadInWidgets}
/// Reports `ref.read` in a widget, and `read` of a `ProviderContainer` in a
/// widget or its state, such as `ProviderScope.containerOf(context).read`.
///
/// A widget watches what it shows at the top of `build`. Work that needs the
/// latest value of a provider goes in a method of a Notifier, which the widget
/// calls.
///
/// ```dart
/// onPressed: () => ref.read(trackerProvider).logTap(), // LINT
///
/// final tracker = ref.watch(trackerProvider); // OK
/// ```
/// {@endtemplate}
class AvoidRefReadInWidgets extends AnalysisRule {
  /// {@macro one_page_lints.AvoidRefReadInWidgets}
  new() : super(name: code.lowerCaseName, description: code.problemMessage);

  /// The code reported by this rule.
  static const code = LintCode(
    'avoid_ref_read_in_widgets',
    'A widget reads a provider with read.',
    correctionMessage:
        'Try watching the provider at the top of build, and moving the work '
        'that needs its latest value into a method of a Notifier.',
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
    if (isWidgetRefCall(node, 'read')) {
      rule.reportAtNode(node);
    }
  }
}
