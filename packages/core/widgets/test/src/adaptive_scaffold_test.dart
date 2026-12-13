import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgets/widgets.dart';

void main() {
  group('AdaptiveScaffold', () {
    const railKey = Key('rail');
    const paneKey = Key('pane');
    const detailKey = Key('detail');

    Future<void> pumpScaffold(
      WidgetTester tester, {
      required Size size,
      EdgeInsets padding = EdgeInsets.zero,
      Widget pane = const SizedBox.expand(key: paneKey),
      Widget detail = const SizedBox.expand(key: detailKey),
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: size, padding: padding),
            child: AdaptiveLayoutScope(
              sizes: const AdaptiveLayoutSizes(
                railWidth: 88,
                paneWidth: 368,
                minPaneWidth: 320,
                minDetailWidth: 360,
                minHeight: 480,
              ),
              child: AdaptiveScaffold(
                rail: const SizedBox.expand(key: railKey),
                pane: pane,
                detail: detail,
              ),
            ),
          ),
        ),
      );
    }

    Widget paddingProbe(void Function(EdgeInsets padding) onBuild) {
      return Builder(
        builder: (context) {
          onBuild(MediaQuery.paddingOf(context));
          return const SizedBox.expand();
        },
      );
    }

    testWidgets('shows only the pane in a single-pane layout', (
      tester,
    ) async {
      await pumpScaffold(tester, size: const Size(400, 800));

      expect(find.byKey(railKey), findsNothing);
      expect(find.byKey(detailKey), findsNothing);
      expect(
        tester.getRect(find.byKey(paneKey)),
        const Rect.fromLTRB(0, 0, 400, 800),
      );
    });

    testWidgets('puts the rail, the pane, and the detail side by side in a '
        'two-pane layout', (tester) async {
      await pumpScaffold(tester, size: const Size(1280, 800));

      expect(
        tester.getRect(find.byKey(railKey)),
        const Rect.fromLTRB(0, 0, 88, 800),
      );
      expect(
        tester.getRect(find.byKey(paneKey)),
        const Rect.fromLTRB(88, 0, 456, 800),
      );
      expect(
        tester.getRect(find.byKey(detailKey)),
        const Rect.fromLTRB(456, 0, 1280, 800),
      );
    });

    testWidgets('draws a line on the right of the rail and the pane in a '
        'two-pane layout', (tester) async {
      await pumpScaffold(tester, size: const Size(1280, 800));

      Border? borderAbove(Key key) {
        final box = tester.widget<DecoratedBox>(
          find
              .ancestor(
                of: find.byKey(key),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        return (box.decoration as BoxDecoration).border as Border?;
      }

      expect(borderAbove(railKey)?.right.width, 1);
      expect(borderAbove(paneKey)?.right.width, 1);
      expect(
        find.ancestor(
          of: find.byKey(detailKey),
          matching: find.byType(DecoratedBox),
        ),
        findsNothing,
      );
    });

    testWidgets('removes the safe areas between the panes in a two-pane '
        'layout', (tester) async {
      late EdgeInsets panePadding;
      late EdgeInsets detailPadding;

      await pumpScaffold(
        tester,
        size: const Size(1280, 800),
        padding: const EdgeInsets.fromLTRB(40, 20, 30, 10),
        pane: paddingProbe((padding) => panePadding = padding),
        detail: paddingProbe((padding) => detailPadding = padding),
      );

      expect(panePadding, const EdgeInsets.fromLTRB(0, 20, 0, 10));
      expect(detailPadding, const EdgeInsets.fromLTRB(0, 20, 30, 10));
    });

    testWidgets('shows the snack bars of the pane in the pane', (
      tester,
    ) async {
      await pumpScaffold(
        tester,
        size: const Size(1280, 800),
        pane: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('pane'))),
              child: const Text('show'),
            ),
          ),
        ),
        detail: const Scaffold(),
      );

      await tester.tap(find.text('show'));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        tester.getRect(find.byType(SnackBar)).right,
        lessThanOrEqualTo(456),
      );
    });

    testWidgets('keeps the state of a pane with a global key when the layout '
        'changes', (tester) async {
      final pane = Material(
        key: GlobalKey(),
        child: TextField(controller: TextEditingController()),
      );

      await pumpScaffold(tester, size: const Size(400, 800), pane: pane);
      final state = tester.state(find.byType(TextField));

      await pumpScaffold(tester, size: const Size(1280, 800), pane: pane);

      expect(find.byKey(railKey), findsOneWidget);
      expect(tester.state(find.byType(TextField)), same(state));
    });
  });
}
