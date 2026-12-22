import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:analyzer_plugin/utilities/range_factory.dart';

import '../repeated_rows.dart';
import '../types.dart';

/// {@template one_page_lints.ReplaceWithListBuilder}
/// Replaces a list whose `children` have a `for` element or a `map` with
/// widgets that build the rows of the items lazily.
///
/// - A list with only the rows of the items becomes a `ListView.builder`, or a
///   `SliverList.builder` when it is a sliver.
/// - A list that has fixed rows too becomes a `CustomScrollView`, or a
///   `SliverMainAxisGroup` when it is a sliver. The items go in a
///   `SliverList.builder`, a fixed row in a `SliverToBoxAdapter`, and
///   consecutive fixed rows in one `SliverList.list`.
///
/// The fix is offered only when the items are a `List` read from a variable or
/// a property, and when the new widgets take every argument of the old ones. A
/// `Column` has to be the child of its `SingleChildScrollView`.
///
/// A `ListView` without `padding` avoids the system bars by itself, and the
/// `CustomScrollView` that replaces it does not.
/// {@endtemplate}
class ReplaceWithListBuilder extends ResolvedCorrectionProducer {
  /// {@macro one_page_lints.ReplaceWithListBuilder}
  new({required super.context});

  static const _kind = FixKind(
    'one_page_lints.fix.replaceWithListBuilder',
    DartFixKindPriority.standard,
    'Build the rows of the items lazily',
  );

  /// The arguments that a `ListView` and a `CustomScrollView` share.
  static const _scrollViewArguments = {
    'key',
    'scrollDirection',
    'reverse',
    'controller',
    'primary',
    'physics',
    'shrinkWrap',
    'cacheExtent',
    'scrollCacheExtent',
    'semanticChildCount',
    'dragStartBehavior',
    'keyboardDismissBehavior',
    'restorationId',
    'clipBehavior',
    'hitTestBehavior',
  };

  @override
  CorrectionApplicability get applicability => .singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final list = node.thisOrAncestorOfType<InstanceCreationExpression>();
    final children = list == null ? null : namedArgument(list, 'children');
    if (list == null ||
        children == null ||
        !listsRepeatedRows(children.argumentExpression)) {
      return;
    }
    final InstanceCreationExpression replaced;
    if (isFlutterType(list.staticType, 'Column')) {
      final scrollView = _scrollViewOf(list);
      if (scrollView == null) {
        return;
      }
      replaced = scrollView;
    } else {
      replaced = list;
    }
    final writer = _ListWriter(
      utils.getRangeText,
      replaced.constructorName.type.importPrefix,
    );
    final code = switch (list.staticType) {
      final type when isFlutterType(type, 'SliverList') => writer.sliverList(
        _otherArguments(list, 'children'),
        children.argumentExpression,
      ),
      final type when isFlutterType(type, 'Column') => writer.scrollView(
        _otherArguments(replaced, 'child'),
        children.argumentExpression,
        padsSystemBars: false,
      ),
      _ => writer.scrollView(
        _otherArguments(list, 'children'),
        children.argumentExpression,
        padsSystemBars: true,
      ),
    };
    if (code == null || writer.dropsComments(replaced)) {
      return;
    }
    await builder.addDartFileEdit(file, (builder) {
      builder
        ..addSimpleReplacement(range.node(replaced), code)
        ..format(range.node(replaced));
    });
  }

  /// The `SingleChildScrollView` whose child is [column], or null when it has
  /// another child or [column] lays out the rows in a way that a list cannot.
  InstanceCreationExpression? _scrollViewOf(
    InstanceCreationExpression column,
  ) {
    final keepsLayout = _otherArguments(column, 'children').every(
      (argument) => switch (argument.name.lexeme) {
        'mainAxisSize' => true,
        'crossAxisAlignment' => const {'start', 'stretch'}.contains(
          argument.argumentExpression.toSource().split('.').last,
        ),
        _ => false,
      },
    );
    final scrollView = column.parent?.parent?.parent;
    return keepsLayout &&
            scrollView is InstanceCreationExpression &&
            isFlutterType(scrollView.staticType, 'SingleChildScrollView')
        ? scrollView
        : null;
  }

  List<NamedArgument> _otherArguments(
    InstanceCreationExpression node,
    String name,
  ) => node.argumentList.arguments
      .whereType<NamedArgument>()
      .where((argument) => argument.name.lexeme != name)
      .toList();
}

/// Writes the lists that [ReplaceWithListBuilder] puts in the code, and
/// remembers which parts of the old code they keep.
class _ListWriter {
  new(this._textOf, ImportPrefixReference? importPrefix)
    : _prefix = importPrefix == null ? '' : '${importPrefix.name.lexeme}.';

  final String Function(SourceRange range) _textOf;
  final String _prefix;
  final _keptRanges = <SourceRange>[];

  /// Whether [node] has a comment outside the parts kept so far.
  bool dropsComments(AstNode node) {
    for (
      var token = node.beginToken.next;
      token != null && token.offset < node.end;
      token = token.next
    ) {
      for (
        Token? comment = token.precedingComments;
        comment != null;
        comment = comment.next
      ) {
        final offset = comment.offset;
        if (!_keptRanges.any((range) => range.contains(offset))) {
          return true;
        }
      }
    }
    return false;
  }

  /// A `ListView.builder` or a `CustomScrollView` with [arguments] and the
  /// rows of [children], or null when they cannot be written.
  String? scrollView(
    List<NamedArgument> arguments,
    Expression children, {
    required bool padsSystemBars,
  }) {
    final padding = arguments
        .where((argument) => argument.name.lexeme == 'padding')
        .firstOrNull;
    if (_onlyRepeatedRows(children) case final rows?) {
      final builder = _builderArguments(rows);
      return builder == null
          ? null
          : _call('ListView.builder', [
              ...arguments.map(_keep),
              if (padding == null && !padsSystemBars)
                'padding: ${_prefix}EdgeInsets.zero',
              builder,
            ]);
    }
    final others = arguments.where((argument) => argument != padding);
    final slivers = _sliversOf(children);
    if (slivers == null ||
        others.any(
          (argument) => !ReplaceWithListBuilder._scrollViewArguments.contains(
            argument.name.lexeme,
          ),
        )) {
      return null;
    }
    if (padding == null) {
      return _call('CustomScrollView', [
        ...others.map(_keep),
        _slivers(slivers),
      ]);
    }
    if (slivers.length < 2) {
      return null;
    }
    final group = _call('SliverMainAxisGroup', [_slivers(slivers)]);
    final padded = _call('SliverPadding', [_keep(padding), 'sliver: $group']);
    return _call('CustomScrollView', [
      ...others.map(_keep),
      _slivers([padded]),
    ]);
  }

  /// A `SliverList.builder` or a `SliverMainAxisGroup` with [arguments] and
  /// the rows of [children], or null when they cannot be written.
  String? sliverList(List<NamedArgument> arguments, Expression children) {
    if (_onlyRepeatedRows(children) case final rows?) {
      final builder = _builderArguments(rows);
      return builder == null
          ? null
          : _call('SliverList.builder', [...arguments.map(_keep), builder]);
    }
    final slivers = _sliversOf(children);
    if (slivers == null ||
        slivers.length < 2 ||
        arguments.any((argument) => argument.name.lexeme != 'key')) {
      return null;
    }
    return _call('SliverMainAxisGroup', [
      ...arguments.map(_keep),
      _slivers(slivers),
    ]);
  }

  String _call(String name, List<String> arguments) =>
      '$_prefix$name(${arguments.join(', ')})';

  String _slivers(List<String> slivers) => 'slivers: [${slivers.join(', ')}]';

  String _keep(AstNode node) => _keepRange(range.node(node));

  String _keepRange(SourceRange range) {
    _keptRanges.add(range);
    return _textOf(range);
  }

  /// The `for` element or the call of `map` that makes all the rows of
  /// [children], or null when there are other rows.
  AstNode? _onlyRepeatedRows(Expression children) => switch (children) {
    ListLiteral(elements: [final element]) => _repeatedRowsOf(element),
    ListLiteral() => null,
    _ => mapCallOf(children),
  };

  AstNode? _repeatedRowsOf(CollectionElement element) => switch (element) {
    ForElement() => element,
    SpreadElement(:final expression, isNullAware: false) => mapCallOf(
      expression,
    ),
    _ => null,
  };

  List<String>? _sliversOf(Expression children) =>
      children is ListLiteral ? _sliversOfElements(children.elements) : null;

  /// The slivers for [elements], with consecutive fixed rows in one sliver, or
  /// null when one of them cannot be written.
  List<String>? _sliversOfElements(List<CollectionElement> elements) {
    final slivers = <String?>[];
    final fixedRows = <CollectionElement>[];

    void addFixedRows() {
      switch (fixedRows) {
        case []:
          return;
        case [final row]:
          slivers.add(_sliver(row));
        case [final first, ..., final last]:
          final rows = _keepRange(range.startEnd(first, last));
          slivers.add(_call('SliverList.list', ['children: [$rows]']));
      }
      fixedRows.clear();
    }

    for (final element in elements) {
      if (repeatsRows(element)) {
        addFixedRows();
        slivers.add(_sliver(element));
      } else {
        fixedRows.add(element);
      }
    }
    addFixedRows();
    return slivers.contains(null) ? null : slivers.nonNulls.toList();
  }

  String? _sliver(CollectionElement element) {
    if (_repeatedRowsOf(element) case final rows?) {
      final builder = _builderArguments(rows);
      return builder == null ? null : _call('SliverList.builder', [builder]);
    }
    return switch (element) {
      Expression() => _boxAdapter(element),
      IfElement() => _ifElement(element),
      SpreadElement(
        expression: ListLiteral(:final elements),
        isNullAware: false,
      ) =>
        switch (_sliversOfElements(elements)) {
          final slivers? => '...[${slivers.join(', ')}]',
          null => null,
        },
      _ => null,
    };
  }

  String _boxAdapter(Expression row) {
    if (row case InstanceCreationExpression(
      keyword: Token(type: Keyword.CONST),
      :final constructorName,
    )) {
      final child = _keepRange(range.startEnd(constructorName, row));
      return 'const ${_call('SliverToBoxAdapter', ['child: $child'])}';
    }
    return _call('SliverToBoxAdapter', ['child: ${_keep(row)}']);
  }

  String? _ifElement(IfElement element) {
    final IfElement(:ifKeyword, :rightParenthesis, :elseElement) = element;
    final condition = _keepRange(range.startEnd(ifKeyword, rightParenthesis));
    final thenSliver = _sliver(element.thenElement);
    if (elseElement == null) {
      return thenSliver == null ? null : '$condition $thenSliver';
    }
    final elseSliver = _sliver(elseElement);
    return thenSliver == null || elseSliver == null
        ? null
        : '$condition $thenSliver else $elseSliver';
  }

  /// The arguments of a builder for [rows], a `for` element or a call of
  /// `map`, or null when it needs more than the item at an index.
  String? _builderArguments(AstNode rows) {
    if (_usesIndex(rows)) {
      return null;
    }
    switch (rows) {
      case ForElement(
        awaitKeyword: null,
        forLoopParts: ForEachPartsWithDeclaration(
          :final loopVariable,
          :final iterable,
        ),
        body: final Expression row,
      ):
        return _itemBuilder(
          iterable,
          loopVariable.name.lexeme == '_' ? null : _keep(loopVariable),
          () => 'return ${_keep(row)};',
        );
      case ForElement(
        awaitKeyword: null,
        forLoopParts: ForEachPartsWithPattern(
          :final keyword,
          :final pattern,
          :final iterable,
        ),
        body: final Expression row,
      ):
        return _itemBuilder(
          iterable,
          '${keyword.lexeme} ${_keep(pattern)}',
          () => 'return ${_keep(row)};',
        );
      case MethodInvocation(
        isNullAware: false,
        target: final items?,
        argumentList: ArgumentList(
          arguments: [
            FunctionExpression(
              parameters: FormalParameterList(parameters: [final parameter]),
              :final body,
            ),
          ],
        ),
      ):
        final name = parameter.name?.lexeme;
        final type = parameter.type;
        final declaration = [
          'final',
          if (type != null) _keep(type),
          ?name,
        ].join(' ');
        return switch (body) {
          ExpressionFunctionBody(:final expression) => _itemBuilder(
            items,
            name == '_' ? null : declaration,
            () => 'return ${_keep(expression)};',
          ),
          BlockFunctionBody(:final block) => _itemBuilder(
            items,
            name == '_' ? null : declaration,
            () => _keepRange(
              range.endStart(block.leftBracket, block.rightBracket),
            ),
          ),
          _ => null,
        };
      default:
        return null;
    }
  }

  String? _itemBuilder(
    Expression items,
    String? itemDeclaration,
    String Function() writeBody,
  ) {
    if (!_isStoredList(items) || _hidesList(itemDeclaration, items)) {
      return null;
    }
    final list = _keep(items);
    final item = itemDeclaration == null
        ? ''
        : '$itemDeclaration = $list[index];';
    return 'itemCount: $list.length, '
        'itemBuilder: (context, index) { $item ${writeBody()} }';
  }

  /// Whether [itemDeclaration] declares the name that [items] starts with, as
  /// in `for (final diary in diary.links)`.
  bool _hidesList(String? itemDeclaration, Expression items) =>
      itemDeclaration != null &&
      itemDeclaration.split(RegExp(r'\W+')).contains(items.beginToken.lexeme);

  /// Whether [items] is a `List` read from a variable or a property, which the
  /// builder can read again for each row.
  bool _isStoredList(Expression items) {
    final type = items.staticType;
    return type is InterfaceType &&
        type.nullabilitySuffix == .none &&
        [type, ...type.allSupertypes].any((t) => t.isDartCoreList) &&
        _isStored(items);
  }

  bool _isStored(Expression expression) => switch (expression) {
    SimpleIdentifier() || PrefixedIdentifier() || ThisExpression() => true,
    PropertyAccess(target: final target?, isNullAware: false) => _isStored(
      target,
    ),
    _ => false,
  };

  /// Whether [node] has the name `index`, which the builder would hide.
  bool _usesIndex(AstNode node) {
    for (
      Token? token = node.beginToken;
      token != null && token.offset < node.end;
      token = token.next
    ) {
      if (token.lexeme == 'index') {
        return true;
      }
    }
    return false;
  }
}
