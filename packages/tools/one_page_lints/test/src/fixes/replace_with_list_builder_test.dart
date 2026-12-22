import 'package:one_page_lints/src/fixes/replace_with_list_builder.dart';
import 'package:one_page_lints/src/rules/avoid_for_in_scrollable_children.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ReplaceWithListBuilderTest);
  });
}

@reflectiveTest
class ReplaceWithListBuilderTest extends RuleTestBase {
  @override
  void setUp() {
    rule = AvoidForInScrollableChildren();
    super.setUp();
  }

  Future<String?> _fix(String code, {required String list}) async {
    await assertLintsOn(code, [list]);
    return applyCorrection(
      ReplaceWithListBuilder.new,
      diagnostic: result.diagnostics.single,
    );
  }

  Future<void> test_forInListView() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  padding: EdgeInsets.zero,
  children: [for (final name in names) Text(name)],
);
''', list: 'ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView.builder(
  padding: EdgeInsets.zero,
  itemCount: names.length,
  itemBuilder: (context, index) {
    final name = names[index];
    return Text(name);
  },
);
''');
  }

  Future<void> test_forWithType() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [for (final String name in names) Text(name)],
);
''', list: 'ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView.builder(
  itemCount: names.length,
  itemBuilder: (context, index) {
    final String name = names[index];
    return Text(name);
  },
);
''');
  }

  Future<void> test_forWithPattern() async {
    final fixed = await _fix(r'''
import 'package:flutter/widgets.dart';

Widget list(List<(int, String)> names) => ListView(
  children: [for (final (id, name) in names) Text('$id $name')],
);
''', list: 'ListView');
    expect(fixed, r'''
import 'package:flutter/widgets.dart';

Widget list(List<(int, String)> names) => ListView.builder(
  itemCount: names.length,
  itemBuilder: (context, index) {
    final (id, name) = names[index];
    return Text('$id $name');
  },
);
''');
  }

  Future<void> test_unusedItem() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [for (final _ in names) const Text('a')],
);
''', list: 'ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView.builder(
  itemCount: names.length,
  itemBuilder: (context, index) {
    return const Text('a');
  },
);
''');
  }

  Future<void> test_spreadOfMap() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [...names.map((name) => Text(name))],
);
''', list: 'ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView.builder(
  itemCount: names.length,
  itemBuilder: (context, index) {
    final name = names[index];
    return Text(name);
  },
);
''');
  }

  Future<void> test_mapToList() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: names.map((String name) => Text(name)).toList(),
);
''', list: 'ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView.builder(
  itemCount: names.length,
  itemBuilder: (context, index) {
    final String name = names[index];
    return Text(name);
  },
);
''');
  }

  Future<void> test_mapWithBlock() async {
    final fixed = await _fix(r'''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: names.map((name) {
    // The name in a sentence.
    final text = 'I am $name';
    return Text(text);
  }).toList(),
);
''', list: 'ListView');
    expect(fixed, r'''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView.builder(
  itemCount: names.length,
  itemBuilder: (context, index) {
    final name = names[index];
    // The name in a sentence.
    final text = 'I am $name';
    return Text(text);
  },
);
''');
  }

  Future<void> test_mapWithUnusedItem() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: names.map((_) => const Text('a')).toList(),
);
''', list: 'ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView.builder(
  itemCount: names.length,
  itemBuilder: (context, index) {
    return const Text('a');
  },
);
''');
  }

  Future<void> test_mapWithBlockAndUnusedItem() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: names.map((_) {
    return const Text('a');
  }).toList(),
);
''', list: 'ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView.builder(
  itemCount: names.length,
  itemBuilder: (context, index) {
    return const Text('a');
  },
);
''');
  }

  Future<void> test_property() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

class Names {
  final names = <String>[];

  Widget list() => ListView(
    children: [for (final name in this.names) Text(name)],
  );
}
''', list: 'ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

class Names {
  final names = <String>[];

  Widget list() => ListView.builder(
    itemCount: this.names.length,
    itemBuilder: (context, index) {
      final name = this.names[index];
      return Text(name);
    },
  );
}
''');
  }

  Future<void> test_columnInScrollView() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SingleChildScrollView(
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final name in names) Text(name)],
  ),
);
''', list: 'Column');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView.builder(
  padding: EdgeInsets.zero,
  itemCount: names.length,
  itemBuilder: (context, index) {
    final name = names[index];
    return Text(name);
  },
);
''');
  }

  Future<void> test_columnInPaddedScrollView() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SingleChildScrollView(
  padding: const EdgeInsets.all(16),
  child: Column(children: [for (final name in names) Text(name)]),
);
''', list: 'Column');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView.builder(
  padding: const EdgeInsets.all(16),
  itemCount: names.length,
  itemBuilder: (context, index) {
    final name = names[index];
    return Text(name);
  },
);
''');
  }

  Future<void> test_sliverList() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SliverList.list(
  key: const Key('names'),
  children: [for (final name in names) Text(name)],
);
''', list: 'SliverList.list');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SliverList.builder(
  key: const Key('names'),
  itemCount: names.length,
  itemBuilder: (context, index) {
    final name = names[index];
    return Text(name);
  },
);
''');
  }

  Future<void> test_fixedRow() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  shrinkWrap: true,
  children: [
    const Text('a'),
    for (final name in names) Text(name),
    Text(names.first),
  ],
);
''', list: 'ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => CustomScrollView(
  shrinkWrap: true,
  slivers: [
    const SliverToBoxAdapter(child: Text('a')),
    SliverList.builder(
      itemCount: names.length,
      itemBuilder: (context, index) {
        final name = names[index];
        return Text(name);
      },
    ),
    SliverToBoxAdapter(child: Text(names.first)),
  ],
);
''');
  }

  Future<void> test_fixedRows() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [
    const Text('a'),
    // The second row.
    const Text('b'),
    for (final name in names) Text(name),
  ],
);
''', list: 'ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => CustomScrollView(
  slivers: [
    SliverList.list(
      children: [
        const Text('a'),
        // The second row.
        const Text('b'),
      ],
    ),
    SliverList.builder(
      itemCount: names.length,
      itemBuilder: (context, index) {
        final name = names[index];
        return Text(name);
      },
    ),
  ],
);
''');
  }

  Future<void> test_fixedRowWithPadding() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  padding: const EdgeInsets.all(16),
  children: [
    const Text('a'),
    for (final name in names) Text(name),
  ],
);
''', list: 'ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => CustomScrollView(
  slivers: [
    SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverMainAxisGroup(
        slivers: [
          const SliverToBoxAdapter(child: Text('a')),
          SliverList.builder(
            itemCount: names.length,
            itemBuilder: (context, index) {
              final name = names[index];
              return Text(name);
            },
          ),
        ],
      ),
    ),
  ],
);
''');
  }

  Future<void> test_fixedRowInColumn() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SingleChildScrollView(
  child: Column(
    children: [
      const Text('a'),
      for (final name in names) Text(name),
    ],
  ),
);
''', list: 'Column');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => CustomScrollView(
  slivers: [
    const SliverToBoxAdapter(child: Text('a')),
    SliverList.builder(
      itemCount: names.length,
      itemBuilder: (context, index) {
        final name = names[index];
        return Text(name);
      },
    ),
  ],
);
''');
  }

  Future<void> test_fixedRowInSliverList() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SliverList.list(
  key: const Key('names'),
  children: [
    const Text('a'),
    for (final name in names) Text(name),
  ],
);
''', list: 'SliverList.list');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SliverMainAxisGroup(
  key: const Key('names'),
  slivers: [
    const SliverToBoxAdapter(child: Text('a')),
    SliverList.builder(
      itemCount: names.length,
      itemBuilder: (context, index) {
        final name = names[index];
        return Text(name);
      },
    ),
  ],
);
''');
  }

  Future<void> test_ifElement() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [
    if (names.isEmpty)
      const Text('a')
    else
      for (final name in names) Text(name),
  ],
);
''', list: 'ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => CustomScrollView(
  slivers: [
    if (names.isEmpty)
      const SliverToBoxAdapter(child: Text('a'))
    else
      SliverList.builder(
        itemCount: names.length,
        itemBuilder: (context, index) {
          final name = names[index];
          return Text(name);
        },
      ),
  ],
);
''');
  }

  Future<void> test_fixedRowInIf() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [
    if (names.isEmpty) const Text('a'),
    for (final name in names) Text(name),
  ],
);
''', list: 'ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => CustomScrollView(
  slivers: [
    if (names.isEmpty) const SliverToBoxAdapter(child: Text('a')),
    SliverList.builder(
      itemCount: names.length,
      itemBuilder: (context, index) {
        final name = names[index];
        return Text(name);
      },
    ),
  ],
);
''');
  }

  Future<void> test_spreadOfList() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [
    if (names.length > 1) ...[
      const Text('a'),
      for (final name in names) Text(name),
    ],
  ],
);
''', list: 'ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => CustomScrollView(
  slivers: [
    if (names.length > 1) ...[
      const SliverToBoxAdapter(child: Text('a')),
      SliverList.builder(
        itemCount: names.length,
        itemBuilder: (context, index) {
          final name = names[index];
          return Text(name);
        },
      ),
    ],
  ],
);
''');
  }

  Future<void> test_importPrefix() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart' as w;

w.Widget list(List<String> names) => w.SingleChildScrollView(
  child: w.Column(
    children: [for (final name in names) w.Text(name)],
  ),
);
''', list: 'w.Column');
    expect(fixed, '''
import 'package:flutter/widgets.dart' as w;

w.Widget list(List<String> names) => w.ListView.builder(
  padding: w.EdgeInsets.zero,
  itemCount: names.length,
  itemBuilder: (context, index) {
    final name = names[index];
    return w.Text(name);
  },
);
''');
  }

  Future<void> test_importPrefixWithFixedRow() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart' as w;

w.Widget list(List<String> names) => w.ListView(
  children: [
    const w.Text('a'),
    for (final name in names) w.Text(name),
  ],
);
''', list: 'w.ListView');
    expect(fixed, '''
import 'package:flutter/widgets.dart' as w;

w.Widget list(List<String> names) => w.CustomScrollView(
  slivers: [
    const w.SliverToBoxAdapter(child: w.Text('a')),
    w.SliverList.builder(
      itemCount: names.length,
      itemBuilder: (context, index) {
        final name = names[index];
        return w.Text(name);
      },
    ),
  ],
);
''');
  }

  Future<void> test_iterable() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(Iterable<String> names) => ListView(children: [for (final name in names) Text(name)]);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_computedList() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [for (final name in names.toList()) Text(name)],
);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_nullAwareSpread() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String>? names) => ListView(
  children: [...?names?.map((name) => Text(name))],
);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_forLoop() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [for (var i = 0; i < names.length; i++) Text(names[i])],
);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_forWithManyRows() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [
    for (final name in names) ...[Text(name), const Text('a')],
  ],
);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_nameOfIndex() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names, int index) => ListView(
  children: [for (final name in names) Text(name + names[index])],
);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_mapOfTearOff() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(children: names.map(Text.new).toList());
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_comment() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [
    // The names.
    for (final name in names) Text(name),
  ],
);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_sharedArgument() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  itemExtent: 48,
  children: [
    const Text('a'),
    for (final name in names) Text(name),
  ],
);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_spreadOfVariable() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names, List<Widget> rows) => ListView(
  children: [
    ...rows,
    for (final name in names) Text(name),
  ],
);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_spreadOfVariableInIf() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names, List<Widget> rows) => ListView(
  children: [
    if (rows.isEmpty) ...rows else for (final name in names) Text(name),
  ],
);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_spreadOfVariableInList() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names, List<Widget> rows) => ListView(
  children: [
    ...[
      ...rows,
      for (final name in names) Text(name),
    ],
  ],
);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_ifWithPadding() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  padding: EdgeInsets.zero,
  children: [
    if (names.length > 1)
      for (final name in names) Text(name),
  ],
);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_computedListWithFixedRow() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [
    const Text('a'),
    for (final name in names.toList()) Text(name),
  ],
);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_computedListInIf() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [
    if (names.length > 1)
      for (final name in names.toList()) Text(name),
  ],
);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_computedListInSliverList() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SliverList.list(
  children: [for (final name in names.toList()) Text(name)],
);
''', list: 'SliverList.list');
    expect(fixed, isNull);
  }

  Future<void> test_sliverListArgument() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SliverList.list(
  addSemanticIndexes: false,
  children: [
    const Text('a'),
    for (final name in names) Text(name),
  ],
);
''', list: 'SliverList.list');
    expect(fixed, isNull);
  }

  Future<void> test_columnAlignment() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SingleChildScrollView(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [for (final name in names) Text(name)],
  ),
);
''', list: 'Column');
    expect(fixed, isNull);
  }

  Future<void> test_columnSpacing() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SingleChildScrollView(
  child: Column(
    spacing: 8,
    children: [for (final name in names) Text(name)],
  ),
);
''', list: 'Column');
    expect(fixed, isNull);
  }

  Future<void> test_columnInNestedWidget() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => SingleChildScrollView(
  child: Center(
    child: Column(children: [for (final name in names) Text(name)]),
  ),
);
''', list: 'Column');
    expect(fixed, isNull);
  }

  Future<void> test_itemNamedAfterList() async {
    final fixed = await _fix('''
import 'package:flutter/widgets.dart';

Widget list(List<String> names) => ListView(
  children: [for (final names in names) Text(names)],
);
''', list: 'ListView');
    expect(fixed, isNull);
  }

  Future<void> test_otherNode() async {
    await assertNoDiagnostics('''
import 'package:flutter/widgets.dart';

final widget = ListView(children: [const Text('a'), const Text('b')]);
''');
    final fixed = await applyCorrection(
      ReplaceWithListBuilder.new,
      selectionOffset: result.content.indexOf('ListView'),
    );
    expect(fixed, isNull);
  }

  Future<void> test_kind() async {
    await assertNoDiagnostics('class Diary {}\n');
    final producer = await createCorrection(ReplaceWithListBuilder.new);
    expect(producer.fixKind?.id, 'one_page_lints.fix.replaceWithListBuilder');
    expect(producer.canBeAppliedAcrossSingleFile, isFalse);
    expect(producer.canBeAppliedAcrossFiles, isFalse);
  }
}
