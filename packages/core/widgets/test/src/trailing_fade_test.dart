import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgets/widgets.dart';

void main() {
  group('TrailingFade', () {
    const key = Key('fade');

    Future<void> pumpRow(WidgetTester tester, {required double width}) {
      return tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox(
                width: 100,
                height: 20,
                child: TrailingFade(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: width,
                      child: const Placeholder(strokeWidth: 100),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    /// The opacity of the pixel at the right edge, from 0 to 255.
    Future<int> rightEdgeOpacity(WidgetTester tester) async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(key),
      );
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        );
        image.dispose();
        return data;
      });
      return bytes!.getUint8((10 * 100 + 99) * 4 + 3);
    }

    testWidgets('fades the right edge until the end is reached', (
      tester,
    ) async {
      await pumpRow(tester, width: 200);
      await tester.pumpAndSettle();
      expect(await rightEdgeOpacity(tester), lessThan(20));

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(-150, 0),
      );
      await tester.pumpAndSettle();
      expect(await rightEdgeOpacity(tester), 255);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(50, 0),
      );
      await tester.pumpAndSettle();
      expect(await rightEdgeOpacity(tester), lessThan(20));
    });

    testWidgets('fades nothing when the content fits', (tester) async {
      await pumpRow(tester, width: 100);
      await tester.pumpAndSettle();

      expect(await rightEdgeOpacity(tester), 255);
    });

    testWidgets('fades when the content grows', (tester) async {
      await pumpRow(tester, width: 100);
      await tester.pumpAndSettle();
      await pumpRow(tester, width: 200);
      await tester.pumpAndSettle();

      expect(await rightEdgeOpacity(tester), lessThan(20));
    });
  });
}
