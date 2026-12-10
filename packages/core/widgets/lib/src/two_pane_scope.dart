import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// {@template widgets.TwoPaneLayout}
/// Where a window is divided into a rail, a pane, and a detail, from left to
/// right.
/// {@endtemplate}
@immutable
class TwoPaneLayout {
  /// {@macro widgets.TwoPaneLayout}
  const new({
    required this.railEnd,
    required this.paneEnd,
    required this.detailStart,
  });

  /// The right edge of the rail, and the left edge of the pane.
  final double railEnd;

  /// The right edge of the pane.
  final double paneEnd;

  /// The left edge of the detail.
  ///
  /// It is larger than [paneEnd] when the window has a hinge between them.
  final double detailStart;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is TwoPaneLayout &&
            other.railEnd == railEnd &&
            other.paneEnd == paneEnd &&
            other.detailStart == detailStart;
  }

  @override
  int get hashCode => Object.hash(railEnd, paneEnd, detailStart);

  @override
  String toString() {
    return 'TwoPaneLayout(railEnd: $railEnd, paneEnd: $paneEnd, '
        'detailStart: $detailStart)';
  }
}

/// {@template widgets.TwoPaneScope}
/// Decides from the size and the posture of the window whether the descendants
/// show a rail, a pane, and a detail side by side.
///
/// The window is divided when the detail keeps [minDetailWidth] next to the
/// rail and a pane of [paneWidth]. A window that is half open along a vertical
/// fold is divided at the fold instead, when both sides have enough room.
/// {@endtemplate}
class TwoPaneScope extends StatelessWidget {
  /// {@macro widgets.TwoPaneScope}
  const new({
    super.key,
    required this.railWidth,
    required this.paneWidth,
    required this.minPaneWidth,
    required this.minDetailWidth,
    required this.minHeight,
    required this.child,
  });

  /// The width of the rail, without the safe area on its left.
  final double railWidth;

  /// The width of the pane when no fold divides the window.
  final double paneWidth;

  /// The smallest width of the pane when a fold divides the window.
  final double minPaneWidth;

  /// The smallest width of the detail.
  final double minDetailWidth;

  /// The smallest height of a window that is divided.
  final double minHeight;

  /// The widget below this widget in the tree.
  final Widget child;

  /// The layout of the nearest [TwoPaneScope], or null when the window is not
  /// divided.
  static TwoPaneLayout? of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_TwoPaneLayoutScope>()
        ?.layout;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final displayFeatures = MediaQuery.displayFeaturesOf(context);

    final railEnd = viewPadding.left + railWidth;
    final detailEnd = size.width - viewPadding.right;

    final fold = displayFeatures
        .where(
          (feature) =>
              feature.state == DisplayFeatureState.postureHalfOpened &&
              feature.bounds.top <= 0 &&
              feature.bounds.bottom >= size.height,
        )
        .map((feature) => feature.bounds)
        .firstOrNull;

    TwoPaneLayout? layout;
    if (size.height < minHeight) {
      layout = null;
    } else if (fold != null &&
        fold.left - railEnd >= minPaneWidth &&
        detailEnd - fold.right >= minDetailWidth) {
      layout = TwoPaneLayout(
        railEnd: railEnd,
        paneEnd: fold.left,
        detailStart: fold.right,
      );
    } else if (detailEnd - railEnd - paneWidth >= minDetailWidth) {
      layout = TwoPaneLayout(
        railEnd: railEnd,
        paneEnd: railEnd + paneWidth,
        detailStart: railEnd + paneWidth,
      );
    }

    return _TwoPaneLayoutScope(layout: layout, child: child);
  }
}

class _TwoPaneLayoutScope extends InheritedWidget {
  const new({required this.layout, required super.child});

  final TwoPaneLayout? layout;

  @override
  bool updateShouldNotify(_TwoPaneLayoutScope oldWidget) {
    return layout != oldWidget.layout;
  }
}
