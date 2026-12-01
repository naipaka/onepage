import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

/// {@template one_page_lints.AvoidGuardsOnOrPatterns}
/// Reports a `when` guard on a logical-or pattern.
///
/// The guard applies to every alternative of the pattern, which a reader can
/// take for the last one only. Match the alternatives first, then check the
/// guard on what they matched.
///
/// ```dart
/// if (shape case Square() || Circle() when isLarge) {} // LINT
///
/// final size = switch (shape) {
///   Square(:final side) => side,
///   Circle(:final radius) => radius * 2,
///   _ => null,
/// };
/// if (size != null && size > 100) {} // OK
/// ```
/// {@endtemplate}
class AvoidGuardsOnOrPatterns extends AnalysisRule {
  /// {@macro one_page_lints.AvoidGuardsOnOrPatterns}
  new() : super(name: code.lowerCaseName, description: code.problemMessage);

  /// The code reported by this rule.
  static const code = LintCode(
    'avoid_guards_on_or_patterns',
    'A logical-or pattern has a when guard.',
    correctionMessage:
        'Try matching the alternatives first and checking the guard on what '
        'they matched.',
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addGuardedPattern(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  new(this.rule);

  final AnalysisRule rule;

  @override
  void visitGuardedPattern(GuardedPattern node) {
    final whenClause = node.whenClause;
    if (whenClause != null &&
        _unparenthesized(node.pattern) is LogicalOrPattern) {
      rule.reportAtNode(whenClause);
    }
  }

  DartPattern _unparenthesized(DartPattern pattern) => switch (pattern) {
    ParenthesizedPattern(:final pattern) => _unparenthesized(pattern),
    _ => pattern,
  };
}
