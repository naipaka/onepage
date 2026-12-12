import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgets/widgets.dart';

void main() {
  group('TwoPaneLayout', () {
    test('equals a layout with the same edges', () {
      TwoPaneLayout layout({double railEnd = 88, double detailStart = 460}) {
        return TwoPaneLayout(
          railEnd: railEnd,
          paneEnd: 456,
          detailStart: detailStart,
        );
      }

      expect(layout(), layout());
      expect(layout().hashCode, layout().hashCode);
      expect(layout(), isNot(layout(railEnd: 100)));
      expect(layout(), isNot(layout(detailStart: 456)));
    });

    test('shows its edges as text', () {
      expect(
        const TwoPaneLayout(
          railEnd: 88,
          paneEnd: 456,
          detailStart: 460,
        ).toString(),
        'TwoPaneLayout(railEnd: 88.0, paneEnd: 456.0, detailStart: 460.0)',
      );
    });
  });

  group('SinglePaneLayout', () {
    test('equals another single-pane layout', () {
      expect(const SinglePaneLayout(), const SinglePaneLayout());
      expect(
        const SinglePaneLayout().hashCode,
        const SinglePaneLayout().hashCode,
      );
      expect(
        const SinglePaneLayout(),
        isNot(const TwoPaneLayout(railEnd: 88, paneEnd: 456, detailStart: 456)),
      );
    });

    test('shows its name as text', () {
      expect(const SinglePaneLayout().toString(), 'SinglePaneLayout()');
    });
  });

  group('AdaptiveLayoutScope', () {
    Future<AdaptiveLayout> pumpLayout(
      WidgetTester tester, {
      required Size size,
      EdgeInsets viewPadding = EdgeInsets.zero,
      List<DisplayFeature> displayFeatures = const [],
    }) async {
      late AdaptiveLayout layout;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: size,
            viewPadding: viewPadding,
            displayFeatures: displayFeatures,
          ),
          child: AdaptiveLayoutScope(
            sizes: const AdaptiveLayoutSizes(
              railWidth: 88,
              paneWidth: 368,
              minPaneWidth: 320,
              minDetailWidth: 360,
              minHeight: 480,
            ),
            child: Builder(
              builder: (context) {
                layout = AdaptiveLayoutScope.of(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      return layout;
    }

    DisplayFeature fold(Rect bounds, DisplayFeatureState state) {
      return DisplayFeature(
        bounds: bounds,
        type: DisplayFeatureType.fold,
        state: state,
      );
    }

    const flatLayout = TwoPaneLayout(
      railEnd: 88,
      paneEnd: 456,
      detailStart: 456,
    );

    testWidgets('divides a window from the width that fits all', (
      tester,
    ) async {
      expect(await pumpLayout(tester, size: const Size(816, 600)), flatLayout);
      expect(
        await pumpLayout(tester, size: const Size(815, 600)),
        const SinglePaneLayout(),
      );
    });

    testWidgets('does not divide a phone in landscape', (tester) async {
      expect(
        await pumpLayout(tester, size: const Size(956, 440)),
        const SinglePaneLayout(),
      );
    });

    testWidgets('keeps the safe area on the left and the right', (
      tester,
    ) async {
      const viewPadding = EdgeInsets.only(left: 40, right: 20);

      expect(
        await pumpLayout(
          tester,
          size: const Size(876, 600),
          viewPadding: viewPadding,
        ),
        const TwoPaneLayout(railEnd: 128, paneEnd: 496, detailStart: 496),
      );
      expect(
        await pumpLayout(
          tester,
          size: const Size(875, 600),
          viewPadding: viewPadding,
        ),
        const SinglePaneLayout(),
      );
    });

    testWidgets('divides a half-open window at a vertical fold', (
      tester,
    ) async {
      expect(
        await pumpLayout(
          tester,
          size: const Size(841, 701),
          displayFeatures: [
            fold(
              const Rect.fromLTRB(415, 0, 425, 701),
              DisplayFeatureState.postureHalfOpened,
            ),
          ],
        ),
        const TwoPaneLayout(railEnd: 88, paneEnd: 415, detailStart: 425),
      );
    });

    testWidgets('ignores a fold with too little room on one side', (
      tester,
    ) async {
      expect(
        await pumpLayout(
          tester,
          size: const Size(841, 701),
          displayFeatures: [
            fold(
              const Rect.fromLTRB(200, 0, 200, 701),
              DisplayFeatureState.postureHalfOpened,
            ),
          ],
        ),
        flatLayout,
      );
    });

    testWidgets('ignores a fold of a flat window', (tester) async {
      expect(
        await pumpLayout(
          tester,
          size: const Size(841, 701),
          displayFeatures: [
            fold(
              const Rect.fromLTRB(420, 0, 420, 701),
              DisplayFeatureState.postureFlat,
            ),
          ],
        ),
        flatLayout,
      );
    });

    testWidgets('ignores a horizontal fold', (tester) async {
      expect(
        await pumpLayout(
          tester,
          size: const Size(701, 841),
          displayFeatures: [
            fold(
              const Rect.fromLTRB(0, 420, 701, 420),
              DisplayFeatureState.postureHalfOpened,
            ),
          ],
        ),
        const SinglePaneLayout(),
      );
    });

    testWidgets('shows one screen at a time without a scope', (tester) async {
      AdaptiveLayout layout = flatLayout;
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            layout = AdaptiveLayoutScope.of(context);
            return const SizedBox.shrink();
          },
        ),
      );
      expect(layout, const SinglePaneLayout());
    });
  });
}
