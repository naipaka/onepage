import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

import 'types.dart';

/// The packages that declare the Riverpod classes.
const _riverpodPackages = {'riverpod', 'flutter_riverpod', 'hooks_riverpod'};

/// Whether [type] is the class [name] of Riverpod or one of its subtypes.
bool _isRiverpodSubtype(DartType? type, String name) =>
    type is InterfaceType &&
    [type, ...type.allSupertypes].any(
      (t) =>
          t.element.name == name &&
          _riverpodPackages.contains(packageNameOf(t.element.library.uri)),
    );

/// Whether [type] is `Ref`, which providers and Notifiers use.
bool isRefType(DartType? type) => _isRiverpodSubtype(type, 'Ref');

/// Whether [type] is `WidgetRef`, which widgets use.
bool isWidgetRefType(DartType? type) => _isRiverpodSubtype(type, 'WidgetRef');

/// Whether [type] is `ProviderContainer`.
bool isProviderContainerType(DartType? type) =>
    _isRiverpodSubtype(type, 'ProviderContainer');

/// Whether [element] is a Notifier class.
bool isNotifierClass(InterfaceElement? element) =>
    _isRiverpodSubtype(element?.thisType, 'AnyNotifier');

/// Whether [element] is a widget or the state of a widget.
bool isWidgetClass(InterfaceElement? element) {
  final type = element?.thisType;
  return isWidgetType(type) || isFlutterSubtype(type, 'State');
}

/// The type of the object that [node] calls a method of: the type of its
/// target, or the extended type for a call without a target in an extension.
DartType? targetTypeOf(MethodInvocation node) {
  final target = node.realTarget;
  if (target != null) {
    return target.staticType;
  }
  final isMember =
      node.methodName.element?.enclosingElement is InterfaceElement;
  final extension = node.thisOrAncestorOfType<ExtensionDeclaration>();
  return isMember ? extension?.declaredFragment?.element.extendedType : null;
}

/// Whether [node] calls the method [name] of `Ref` or `WidgetRef`.
bool isRefCall(MethodInvocation node, String name) {
  if (node.methodName.name != name) {
    return false;
  }
  final type = targetTypeOf(node);
  return isRefType(type) || isWidgetRefType(type);
}

/// Whether [node] calls the method [name] of `WidgetRef`, or of a
/// `ProviderContainer` in a widget or its state.
bool isWidgetRefCall(MethodInvocation node, String name) {
  if (node.methodName.name != name) {
    return false;
  }
  final type = targetTypeOf(node);
  if (isWidgetRefType(type)) {
    return true;
  }
  return isProviderContainerType(type) && isWidgetClass(enclosingClassOf(node));
}

/// The class that declares [node], or null when [node] is not in a class.
InterfaceElement? enclosingClassOf(AstNode node) =>
    node.thisOrAncestorOfType<ClassDeclaration>()?.declaredFragment?.element;

/// Whether [node] is a function that a provider is generated from, which takes
/// a `Ref`.
bool isFunctionalProvider(FunctionDeclaration node) =>
    node.parent is CompilationUnit &&
    (node.declaredFragment?.element.formalParameters.any(
          (parameter) => isRefType(parameter.type),
        ) ??
        false);

/// The body of the `build` that [node] is in: the `build` of a widget or of a
/// Notifier, a functional provider, or a function that takes a `Ref` or a
/// `WidgetRef`, such as the builder of `Consumer`.
/// Returns null when [node] is in none of them, or in a function inside one.
FunctionBody? enclosingBuildBody(AstNode node) {
  final body = node.thisOrAncestorOfType<FunctionBody>();
  return body != null && isBuildBody(body) ? body : null;
}

/// Whether [body] is the body of a `build` of a widget or of a Notifier, of a
/// functional provider, or of a function that takes a `Ref` or a `WidgetRef`,
/// such as the function given to `Provider`.
bool isBuildBody(FunctionBody body) {
  switch (body.parent) {
    case MethodDeclaration(:final name) when name.lexeme == 'build':
      final element = enclosingClassOf(body);
      return isWidgetClass(element) || isNotifierClass(element);
    case FunctionExpression(:final parent?) when parent is FunctionDeclaration:
      return isFunctionalProvider(parent);
    case FunctionExpression(:final parameters?):
      return parameters.parameters.any((parameter) {
        final type = parameter.declaredFragment?.element.type;
        return isRefType(type) || isWidgetRefType(type);
      });
    default:
      return false;
  }
}

/// The name of the provider that [expression] passes to `watch` or `read`,
/// followed by `Notifier` for `.notifier`. Returns null for `select` and for an
/// expression that does not name a provider.
///
/// The name drops the `Provider` suffix and a leading `_`, so
/// `_diaryQueryProvider` is `diaryQuery`, `cachedDiariesProvider.notifier` is
/// `cachedDiariesNotifier`, and `diariesProvider(month).future` is `diaries`.
String? providerName(Expression expression) {
  switch (expression) {
    case PropertyAccess(
      :final target?,
      propertyName: SimpleIdentifier(:final name),
    ):
      return _memberOfProvider(target, name);
    case PrefixedIdentifier(
          :final prefix,
          identifier: SimpleIdentifier(:final name),
        )
        when prefix.element is! PrefixElement:
      return _memberOfProvider(prefix, name);
    case PrefixedIdentifier(:final identifier):
      return _nameOfProvider(identifier.name);
    case SimpleIdentifier(:final name):
      return _nameOfProvider(name);
    case MethodInvocation(target: null, :final methodName):
      return _nameOfProvider(methodName.name);
    case FunctionExpressionInvocation(:final function):
      return providerName(function);
    default:
      return null;
  }
}

/// Whether [expression] passes a provider with arguments, such as
/// `diariesProvider(month)`, to `watch` or `read`.
bool isProviderWithArguments(Expression expression) => switch (expression) {
  PropertyAccess(:final target?) => isProviderWithArguments(target),
  MethodInvocation(target: null) ||
  FunctionExpressionInvocation() => providerName(expression) != null,
  _ => false,
};

String? _memberOfProvider(Expression provider, String member) {
  final name = providerName(provider);
  return switch (member) {
    _ when name == null => null,
    'notifier' => '${name}Notifier',
    'future' => name,
    _ => null,
  };
}

String? _nameOfProvider(String identifier) {
  const suffix = 'Provider';
  if (!identifier.endsWith(suffix) || identifier.length == suffix.length) {
    return null;
  }
  final name = identifier.substring(0, identifier.length - suffix.length);
  return name.startsWith('_') ? name.substring(1) : name;
}
