import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../riverpod.dart';

/// {@template one_page_lints.PreferRefReadInGetters}
/// Reports `ref.read` in a class outside a getter that only reads a provider
/// and is named after it.
///
/// The getter of `diaryQueryProvider` is `_diaryQuery`, and the one of
/// `cachedDiariesProvider.notifier` is `_cachedDiariesNotifier`. A provider
/// with arguments is read in a private method whose name starts with the name
/// of the provider, such as `_diariesIn(month)` for `diariesProvider(month)`.
/// The methods of the class then use the getters, so every provider that the
/// class reads is listed in one place.
///
/// ```dart
/// Future<void> delete(int id) async {
///   await ref.read(diaryCommandProvider).delete(id); // LINT
/// }
///
/// DiaryCommand get _diaryCommand => ref.read(diaryCommandProvider); // OK
/// ```
/// {@endtemplate}
class PreferRefReadInGetters extends AnalysisRule {
  /// {@macro one_page_lints.PreferRefReadInGetters}
  new() : super(name: code.lowerCaseName, description: code.problemMessage);

  /// The code reported by this rule.
  static const code = LintCode(
    'prefer_ref_read_in_getters',
    "The provider isn't read in a getter named after it.",
    correctionMessage:
        'Try reading it in a private getter named after the provider, or in a '
        'private method for a provider with arguments, and using that instead.',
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
    final isRead =
        node.methodName.name == 'read' &&
        isRefType(node.realTarget?.staticType);
    if (!isRead || node.thisOrAncestorOfType<ClassDeclaration>() == null) {
      return;
    }
    if (!_isInReader(node)) {
      rule.reportAtNode(node);
    }
  }

  /// Whether [read] is the whole body of a getter or a method of a class
  /// named after the provider that [read] reads.
  bool _isInReader(MethodInvocation read) {
    final body = read.parent;
    final member = body?.parent;
    if (body is! ExpressionFunctionBody || member is! MethodDeclaration) {
      return false;
    }
    final provider =
        read.argumentList.arguments.firstOrNull?.argumentExpression;
    if (provider == null) {
      return false;
    }
    final name = providerName(provider);
    if (name == null) {
      return false;
    }
    final memberName = member.name.lexeme;
    if (member.isGetter) {
      return memberName == '_$name';
    }
    return isProviderWithArguments(provider) && memberName.startsWith('_$name');
  }
}
