import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

/// {@template one_page_lints.AvoidLongConditions}
/// Reports the condition of an `if` and the guard of a `when` that have 3 or
/// more `&&` and `||` operators, or that mix `&&` and `||` without
/// parentheses.
///
/// A local variable named by meaning tells what each part of the condition
/// checks.
///
/// ```dart
/// if (a && b && c && d) {} // LINT
/// if (a && b || c) {} // LINT
///
/// final isReady = a && b;
/// final isAllowed = c && d;
/// if (isReady && isAllowed) {} // OK
/// ```
/// {@endtemplate}
class AvoidLongConditions extends AnalysisRule {
  /// {@macro one_page_lints.AvoidLongConditions}
  new() : super(name: code.lowerCaseName, description: code.problemMessage);

  /// The code reported by this rule.
  static const code = LintCode(
    'avoid_long_conditions',
    'The condition has 3 or more && and || operators, or mixes && and || '
        'without parentheses.',
    correctionMessage:
        'Try putting parts of the condition in local variables named by '
        'their meaning.',
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final visitor = _Visitor(this);
    registry
      ..addIfStatement(this, visitor)
      ..addIfElement(this, visitor)
      ..addWhenClause(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  new(this.rule);

  final AnalysisRule rule;

  @override
  void visitIfStatement(IfStatement node) => _check(node.expression);

  @override
  void visitIfElement(IfElement node) => _check(node.expression);

  @override
  void visitWhenClause(WhenClause node) => _check(node.expression);

  void _check(Expression condition) {
    final counter = _LogicalOperatorCounter();
    condition.accept(counter);
    if (counter.count >= 3 || counter.mixesWithoutParentheses) {
      rule.reportAtNode(condition);
    }
  }
}

/// Counts the `&&` and `||` operators of a condition, outside the functions
/// in it.
class _LogicalOperatorCounter extends RecursiveAstVisitor<void> {
  int count = 0;

  bool mixesWithoutParentheses = false;

  @override
  void visitBinaryExpression(BinaryExpression node) {
    final operator = _logicalOperatorOf(node);
    if (operator != null) {
      count++;
      final operands = [node.leftOperand, node.rightOperand];
      if (operands.any((operand) {
        final operandOperator = _logicalOperatorOf(operand);
        return operandOperator != null && operandOperator != operator;
      })) {
        mixesWithoutParentheses = true;
      }
    }
    super.visitBinaryExpression(node);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  TokenType? _logicalOperatorOf(Expression expression) => switch (expression) {
    BinaryExpression(operator: Token(:final type))
        when type == TokenType.AMPERSAND_AMPERSAND ||
            type == TokenType.BAR_BAR =>
      type,
    _ => null,
  };
}
