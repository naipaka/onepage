import 'package:material_ui/material_ui.dart';

import 'adaptive_layout_scope.dart';

/// {@template widgets.AdaptiveScaffold}
/// Lays out a [rail], a [pane], and a [detail] by the [AdaptiveLayout] of the
/// nearest [AdaptiveLayoutScope].
///
/// A [SinglePaneLayout] shows only the pane. A [TwoPaneLayout] shows the three
/// side by side, with a line on the right of the rail and the pane. The pane
/// has no safe area on its left and right, and shows its own snack bars. The
/// detail has no safe area on its left.
/// {@endtemplate}
class AdaptiveScaffold extends StatelessWidget {
  /// {@macro widgets.AdaptiveScaffold}
  const new({
    super.key,
    required this.rail,
    required this.pane,
    required this.detail,
  });

  /// The navigation on the left of a [TwoPaneLayout].
  final Widget rail;

  /// The widget that every layout shows, between the rail and the detail in a
  /// [TwoPaneLayout].
  final Widget pane;

  /// The widget on the right of a [TwoPaneLayout].
  final Widget detail;

  @override
  Widget build(BuildContext context) {
    return switch (AdaptiveLayoutScope.of(context)) {
      SinglePaneLayout() => pane,
      TwoPaneLayout(:final railEnd, :final paneEnd, :final detailStart) =>
        ColoredBox(
          color: Theme.of(context).colorScheme.surface,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: railEnd,
                child: _RightBorder(child: rail),
              ),
              SizedBox(
                width: paneEnd - railEnd,
                child: Semantics(
                  container: true,
                  child: _RightBorder(
                    child: MediaQuery.removePadding(
                      context: context,
                      removeLeft: true,
                      removeRight: true,
                      child: ScaffoldMessenger(child: pane),
                    ),
                  ),
                ),
              ),
              SizedBox(width: detailStart - paneEnd),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeLeft: true,
                  child: detail,
                ),
              ),
            ],
          ),
        ),
    };
  }
}

/// Draws a line on the right of [child].
class _RightBorder extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(
            color: colorScheme.onSurface.withValues(alpha: 0.15),
          ),
        ),
      ),
      child: child,
    );
  }
}
