import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/type.dart';

/// The argument [name] of [node], or null when it is not given.
NamedArgument? namedArgument(InstanceCreationExpression node, String name) =>
    node.argumentList.arguments
        .whereType<NamedArgument>()
        .where((argument) => argument.name.lexeme == name)
        .firstOrNull;

/// Whether [element] adds a row for each item of a collection: a `for`
/// element, a spread of `map`, or an `if` element or a spread that has one.
bool repeatsRows(CollectionElement element) => switch (element) {
  ForElement() => true,
  SpreadElement(:final expression) => listsRepeatedRows(expression),
  IfElement(:final thenElement, :final elseElement) =>
    repeatsRows(thenElement) ||
        (elseElement != null && repeatsRows(elseElement)),
  _ => false,
};

/// Whether [expression] is a list with an element that repeats rows, or a call
/// of `map` that makes the rows.
bool listsRepeatedRows(Expression expression) => switch (expression) {
  ListLiteral(:final elements) => elements.any(repeatsRows),
  _ => mapCallOf(expression) != null,
};

/// The call of `map` on a collection that [expression] is, also when `toList`
/// follows it, or null when [expression] is something else.
MethodInvocation? mapCallOf(Expression expression) {
  if (expression is! MethodInvocation) {
    return null;
  }
  final target = expression.target;
  return switch (expression.methodName.name) {
    'toList' when target != null => mapCallOf(target),
    'map' when _isIterable(target?.staticType) => expression,
    _ => null,
  };
}

bool _isIterable(DartType? type) =>
    type is InterfaceType &&
    [type, ...type.allSupertypes].any((t) => t.isDartCoreIterable);
