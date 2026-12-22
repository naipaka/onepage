import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// {@template widgets.AdaptiveLayout}
/// How a window shows its screens: one at a time, or a rail, a pane, and a
/// detail side by side.
/// {@endtemplate}
@immutable
sealed class AdaptiveLayout {
  /// {@macro widgets.AdaptiveLayout}
  const new();
}

/// {@template widgets.SinglePaneLayout}
/// A window that shows one screen at a time.
/// {@endtemplate}
final class SinglePaneLayout extends AdaptiveLayout {
  /// {@macro widgets.SinglePaneLayout}
  const new();

  @override
  bool operator ==(Object other) => other is SinglePaneLayout;

  @override
  int get hashCode => (SinglePaneLayout).hashCode;

  @override
  String toString() => 'SinglePaneLayout()';
}

/// {@template widgets.TwoPaneLayout}
/// A window divided into a rail, a pane, and a detail, from left to right.
/// {@endtemplate}
final class TwoPaneLayout extends AdaptiveLayout {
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

/// {@template widgets.AdaptiveLayoutSizes}
/// The sizes that [AdaptiveLayoutScope] decides the layout with.
/// {@endtemplate}
@immutable
class AdaptiveLayoutSizes {
  /// {@macro widgets.AdaptiveLayoutSizes}
  const new({
    required this.railWidth,
    required this.paneWidth,
    required this.minPaneWidth,
    required this.minDetailWidth,
    required this.minHeight,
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
}

/// {@template widgets.AdaptiveLayoutScope}
/// Decides the [AdaptiveLayout] of the descendants from the size and the
/// posture of the window.
///
/// The window is divided into a [TwoPaneLayout] when the detail keeps
/// [AdaptiveLayoutSizes.minDetailWidth] next to the rail and a pane of
/// [AdaptiveLayoutSizes.paneWidth]. A window that is half open along a
/// vertical fold is divided at the fold instead, when both sides have enough
/// room.
/// {@endtemplate}
class AdaptiveLayoutScope extends StatelessWidget {
  /// {@macro widgets.AdaptiveLayoutScope}
  const new({super.key, required this.sizes, required this.child});

  /// The sizes to decide the layout with.
  final AdaptiveLayoutSizes sizes;

  /// The widget below this widget in the tree.
  final Widget child;

  /// The layout of the nearest [AdaptiveLayoutScope], or a [SinglePaneLayout]
  /// without one.
  static AdaptiveLayout of(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<_AdaptiveLayoutModel>()
            ?.layout ??
        const SinglePaneLayout();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final displayFeatures = MediaQuery.displayFeaturesOf(context);

    final railEnd = viewPadding.left + sizes.railWidth;
    final detailEnd = size.width - viewPadding.right;

    bool isVerticalHalfOpenedFold(DisplayFeature feature) {
      final isHalfOpened =
          feature.state == DisplayFeatureState.postureHalfOpened;
      final crossesWindow =
          feature.bounds.top <= 0 && feature.bounds.bottom >= size.height;
      return isHalfOpened && crossesWindow;
    }

    bool hasRoomAround(Rect fold) {
      final paneFits = fold.left - railEnd >= sizes.minPaneWidth;
      final detailFits = detailEnd - fold.right >= sizes.minDetailWidth;
      return paneFits && detailFits;
    }

    final fold = displayFeatures
        .where(isVerticalHalfOpenedFold)
        .map((feature) => feature.bounds)
        .firstOrNull;

    final AdaptiveLayout layout;
    if (size.height < sizes.minHeight) {
      layout = const SinglePaneLayout();
    } else if (fold case final fold? when hasRoomAround(fold)) {
      layout = TwoPaneLayout(
        railEnd: railEnd,
        paneEnd: fold.left,
        detailStart: fold.right,
      );
    } else if (detailEnd - railEnd - sizes.paneWidth >= sizes.minDetailWidth) {
      layout = TwoPaneLayout(
        railEnd: railEnd,
        paneEnd: railEnd + sizes.paneWidth,
        detailStart: railEnd + sizes.paneWidth,
      );
    } else {
      layout = const SinglePaneLayout();
    }

    return _AdaptiveLayoutModel(layout: layout, child: child);
  }
}

class _AdaptiveLayoutModel extends InheritedWidget {
  const new({required this.layout, required super.child});

  final AdaptiveLayout layout;

  @override
  bool updateShouldNotify(_AdaptiveLayoutModel oldWidget) {
    return layout != oldWidget.layout;
  }
}
