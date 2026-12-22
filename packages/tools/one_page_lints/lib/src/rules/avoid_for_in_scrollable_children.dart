import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

import '../repeated_rows.dart';
import '../types.dart';

/// {@template one_page_lints.AvoidForInScrollableChildren}
/// Reports a `ListView`, a `SliverList`, and a `Column` in a
/// `SingleChildScrollView` whose `children` have a `for` element or a `map`.
///
/// Such a list builds the rows of all the items at once, also the ones out of
/// the screen. A builder builds only the rows near the screen.
///
/// - When all the rows come from the items, use `ListView.builder`.
/// - When the list has fixed rows too, use a `CustomScrollView` with a
///   `SliverList.builder` for the items and a `SliverToBoxAdapter` for a fixed
///   row. The fixed rows scroll together with the items.
///
/// Children written one by one are allowed.
///
/// ```dart
/// ListView(
///   children: [
///     Header(),
///     for (final diary in diaries) DiaryTile(diary), // LINT
///   ],
/// );
///
/// CustomScrollView(
///   slivers: [
///     SliverToBoxAdapter(child: Header()),
///     SliverList.builder( // OK
///       itemCount: diaries.length,
///       itemBuilder: (context, index) => DiaryTile(diaries[index]),
///     ),
///   ],
/// );
/// ```
/// {@endtemplate}
class AvoidForInScrollableChildren extends AnalysisRule {
  /// {@macro one_page_lints.AvoidForInScrollableChildren}
  new() : super(name: code.lowerCaseName, description: code.problemMessage);

  /// The code reported by this rule.
  static const code = LintCode(
    'avoid_for_in_scrollable_children',
    'The scrollable list builds the rows of all the items at once.',
    correctionMessage:
        'Try using ListView.builder when all the rows come from the items. '
        'When the list has fixed rows too, try using a CustomScrollView with '
        'a SliverList.builder for the items and a SliverToBoxAdapter for a '
        'fixed row, so that they scroll together.',
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  new(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final children = namedArgument(node, 'children')?.argumentExpression;
    if (children != null && _scrolls(node) && listsRepeatedRows(children)) {
      rule.reportAtNode(node.constructorName);
    }
  }

  bool _scrolls(InstanceCreationExpression node) {
    final type = node.staticType;
    return isFlutterType(type, 'ListView') ||
        isFlutterType(type, 'SliverList') ||
        (isFlutterType(type, 'Column') && _isInVerticalScrollView(node));
  }

  /// Whether [column] is in a `SingleChildScrollView` that scrolls vertically.
  ///
  /// A function that returns no widget, such as an event handler, ends the
  /// search, because its widgets are shown somewhere else, as in a dialog.
  bool _isInVerticalScrollView(InstanceCreationExpression column) {
    for (var node = column.parent; node != null; node = node.parent) {
      if (node is FunctionExpression && !_returnsWidget(node)) {
        return false;
      }
      if (node is InstanceCreationExpression &&
          isFlutterType(node.staticType, 'SingleChildScrollView')) {
        final direction = namedArgument(node, 'scrollDirection');
        return direction?.argumentExpression.toSource().endsWith(
              'horizontal',
            ) !=
            true;
      }
    }
    return false;
  }

  bool _returnsWidget(FunctionExpression function) =>
      switch (function.staticType) {
        FunctionType(:final returnType) => isWidgetType(returnType),
        _ => false,
      };
}
