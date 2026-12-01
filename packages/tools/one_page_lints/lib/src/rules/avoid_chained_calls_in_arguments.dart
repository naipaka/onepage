import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../types.dart';

/// {@template one_page_lints.AvoidChainedCallsInArguments}
/// Reports an argument whose chain of method calls has 3 or more links. A list
/// or set literal at the start of the chain counts as a link. The arguments of
/// a widget constructor are not reported.
///
/// A local variable named by meaning tells what the argument is.
///
/// ```dart
/// _save([term, ...terms].take(maxCount).toList()); // LINT
///
/// final recentTerms = [term, ...terms].take(maxCount).toList();
/// _save(recentTerms); // OK
/// ```
/// {@endtemplate}
class AvoidChainedCallsInArguments extends AnalysisRule {
  /// {@macro one_page_lints.AvoidChainedCallsInArguments}
  new() : super(name: code.lowerCaseName, description: code.problemMessage);

  /// The code reported by this rule.
  static const code = LintCode(
    'avoid_chained_calls_in_arguments',
    'The argument chains 3 or more method calls.',
    correctionMessage:
        'Try putting the argument in a local variable named by its meaning.',
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addArgumentList(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  new(this.rule);

  final AnalysisRule rule;

  @override
  void visitArgumentList(ArgumentList node) {
    if (node.parent case InstanceCreationExpression(:final staticType)
        when isWidgetType(staticType)) {
      return;
    }
    for (final argument in node.arguments) {
      final expression = argument.argumentExpression;
      if (_chainLengthOf(expression) >= 3) {
        rule.reportAtNode(expression);
      }
    }
  }

  /// The number of method calls in the chain that ends with [expression],
  /// counting a list or set literal at its start.
  int _chainLengthOf(Expression expression) {
    var length = 0;
    Expression? link = expression;
    while (link != null) {
      switch (link) {
        case MethodInvocation(:final target):
          length++;
          link = target;
        case PropertyAccess(:final target):
          link = target;
        case ParenthesizedExpression(:final expression):
          link = expression;
        case PostfixExpression(
          operator: Token(type: TokenType.BANG),
          :final operand,
        ):
          link = operand;
        case ListLiteral() || SetOrMapLiteral(isSet: true):
          length++;
          link = null;
        case _:
          link = null;
      }
    }
    return length;
  }
}
