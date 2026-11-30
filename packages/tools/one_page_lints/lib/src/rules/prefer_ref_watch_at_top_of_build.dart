import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../riverpod.dart';

/// {@template one_page_lints.PreferRefWatchAtTopOfBuild}
/// Reports `ref.watch` outside the top of `build`, `ref.read` in a functional
/// provider, and the statements at the top of `build` that are out of order.
///
/// `build` here is the `build` of a widget or of a Notifier, a functional
/// provider, or a function that takes a `Ref` or a `WidgetRef`, such as the
/// builder of `Consumer`. Its first statements watch providers into
/// variables, watch a provider to keep it running, or return a watched value.
/// The statements that listen to providers come next, then the ones that call
/// hooks, then the rest. Watching only there shows what `build` depends on in
/// one place, and a provider that a functional provider reads with `read` does
/// not rebuild it.
///
/// ```dart
/// Widget build(BuildContext context, WidgetRef ref) {
///   final diaries = ref.watch(cachedDiariesProvider); // OK
///   final controller = useScrollController();
///   final settings = ref.watch(settingsProvider); // LINT
///   return Text(ref.watch(titleProvider)); // LINT
/// }
/// ```
/// {@endtemplate}
class PreferRefWatchAtTopOfBuild extends MultiAnalysisRule {
  /// {@macro one_page_lints.PreferRefWatchAtTopOfBuild}
  new() : super(name: watchCode.lowerCaseName, description: _description);

  static const _description =
      'Watch providers at the top of build, then listen, then call hooks.';

  /// The code for `ref.watch` outside the top of `build`.
  static const watchCode = LintCode(
    'prefer_ref_watch_at_top_of_build',
    'The provider is watched outside the top of build.',
    correctionMessage:
        'Try watching it into a variable at the top of build, before the '
        'other statements.',
    uniqueName: 'LintCode.prefer_ref_watch_at_top_of_build.watch',
  );

  /// The code for `ref.read` in a functional provider.
  static const readCode = LintCode(
    'prefer_ref_watch_at_top_of_build',
    'A functional provider reads a provider with read.',
    correctionMessage: 'Try watching it at the top of the function.',
    uniqueName: 'LintCode.prefer_ref_watch_at_top_of_build.read',
  );

  /// The code for a statement out of order at the top of `build`.
  static const orderCode = LintCode(
    'prefer_ref_watch_at_top_of_build',
    'The statement is out of order at the top of build.',
    correctionMessage:
        'Try watching providers first, then listening to providers, then '
        'calling hooks.',
    uniqueName: 'LintCode.prefer_ref_watch_at_top_of_build.order',
  );

  @override
  List<DiagnosticCode> get diagnosticCodes => [watchCode, readCode, orderCode];

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final visitor = _Visitor(this);
    registry
      ..addMethodInvocation(this, visitor)
      ..addBlockFunctionBody(this, visitor);
  }
}

/// The kinds of statements at the top of `build`, in the order they go.
enum _Kind { watch, listen, hook, other }

class _Visitor extends SimpleAstVisitor<void> {
  new(this.rule);

  final MultiAnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (isRefCall(node, 'watch') && !_isAtTop(node)) {
      rule.reportAtNode(
        node,
        diagnosticCode: PreferRefWatchAtTopOfBuild.watchCode,
      );
    }
    if (isRefCall(node, 'read') && _isInFunctionalProvider(node)) {
      rule.reportAtNode(
        node,
        diagnosticCode: PreferRefWatchAtTopOfBuild.readCode,
      );
    }
  }

  @override
  void visitBlockFunctionBody(BlockFunctionBody node) {
    if (!isBuildBody(node)) {
      return;
    }
    var latest = _Kind.watch;
    for (final statement in node.block.statements) {
      final kind = _kindOf(statement);
      final isOutOfOrder = kind != _Kind.watch && kind.index < latest.index;
      if (isOutOfOrder) {
        rule.reportAtNode(
          statement,
          diagnosticCode: PreferRefWatchAtTopOfBuild.orderCode,
        );
      }
      if (kind.index > latest.index) {
        latest = kind;
      }
    }
  }

  /// Whether [watch] is in a statement at the top of a `build`, or is the
  /// expression body of one.
  bool _isAtTop(MethodInvocation watch) {
    final parent = _valueOf(watch).parent;
    if (parent is ExpressionFunctionBody) {
      return isBuildBody(parent);
    }
    final statement = switch (parent) {
      VariableDeclaration(parent: VariableDeclarationList(:final parent?)) =>
        parent,
      final ReturnStatement statement => statement,
      final ExpressionStatement statement => statement,
      _ => null,
    };
    if (statement is! Statement) {
      return false;
    }
    final block = statement.parent;
    final body = block?.parent;
    if (block is! Block || body is! BlockFunctionBody || !isBuildBody(body)) {
      return false;
    }
    final before = block.statements.takeWhile((s) => s != statement);
    return before.every((s) => _kindOf(s) == _Kind.watch);
  }

  /// The expression whose value [watch] gives: [watch] with the members
  /// accessed on its result, an `await`, parentheses, and a `!`.
  Expression _valueOf(MethodInvocation watch) {
    Expression value = watch;
    while (true) {
      final parent = value.parent;
      final isPartOfValue = switch (parent) {
        PropertyAccess(:final target) => target == value,
        MethodInvocation(:final target) => target == value,
        AwaitExpression() => true,
        ParenthesizedExpression() => true,
        PostfixExpression() => true,
        _ => false,
      };
      if (!isPartOfValue || parent is! Expression) {
        return value;
      }
      value = parent;
    }
  }

  bool _isInFunctionalProvider(AstNode node) {
    final function = node.thisOrAncestorMatching(
      (n) => n is FunctionDeclaration && n.parent is CompilationUnit,
    );
    return function is FunctionDeclaration && isFunctionalProvider(function);
  }

  _Kind _kindOf(Statement statement) {
    final values = switch (statement) {
      VariableDeclarationStatement(:final variables) => [
        for (final variable in variables.variables) variable.initializer,
      ],
      ExpressionStatement(:final expression) => [expression],
      _ => const <Expression?>[],
    };
    final calls = [for (final value in values) _callOf(value)];
    if (calls.isEmpty) {
      return _Kind.other;
    }
    bool all(bool Function(InvocationExpression? call) test) =>
        calls.every(test);
    if (all((call) => call is MethodInvocation && isRefCall(call, 'watch'))) {
      return _Kind.watch;
    }
    final isListen = all(
      (call) => call is MethodInvocation && isRefCall(call, 'listen'),
    );
    if (statement is ExpressionStatement && isListen) {
      return _Kind.listen;
    }
    if (all((call) => call != null && _isHook(call))) {
      return _Kind.hook;
    }
    return _Kind.other;
  }

  /// The call that [value] starts with, under an `await`, parentheses, a
  /// `!`, and the members accessed on its result.
  InvocationExpression? _callOf(Expression? value) {
    var current = value;
    while (true) {
      switch (current) {
        case AwaitExpression(:final expression):
          current = expression;
        case ParenthesizedExpression(:final expression):
          current = expression;
        case PostfixExpression(:final operand):
          current = operand;
        case PropertyAccess(:final target?):
          current = target;
        case MethodInvocation(:final target?)
            when target is MethodInvocation || target is PropertyAccess:
          current = target;
        case final MethodInvocation call:
          return call;
        case final FunctionExpressionInvocation call:
          return call;
        default:
          return null;
      }
    }
  }

  /// Whether [call] calls a hook, such as `useState(0)`. Some hooks, such as
  /// `useTextEditingController`, are objects with a `call` method.
  bool _isHook(InvocationExpression call) {
    final name = switch (call) {
      MethodInvocation(target: null, :final methodName) => methodName.name,
      FunctionExpressionInvocation(function: SimpleIdentifier(:final name)) =>
        name,
      _ => null,
    };
    return name != null && RegExp('^use[A-Z]').hasMatch(name);
  }
}
