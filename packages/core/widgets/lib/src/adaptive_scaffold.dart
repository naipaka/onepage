import 'package:material_ui/material_ui.dart';

import 'adaptive_layout_scope.dart';

/// {@template widgets.AdaptiveScaffold}
/// Lays out a [rail], a [pane], and a [detail] by the [AdaptiveLayout] of the
/// nearest [AdaptiveLayoutScope].
///
/// A [SinglePaneLayout] shows only the detail. A [TwoPaneLayout] shows the
/// three side by side, and the detail has no safe area on its left. The
/// detail keeps its state when the layout changes.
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

  /// The widget between the rail and the detail of a [TwoPaneLayout].
  final Widget pane;

  /// The main content, which every layout shows.
  final Widget detail;

  @override
  Widget build(BuildContext context) {
    final layout = AdaptiveLayoutScope.of(context);

    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (layout case TwoPaneLayout(
            :final railEnd,
            :final paneEnd,
            :final detailStart,
          )) ...[
            SizedBox(width: railEnd, child: rail),
            SizedBox(width: paneEnd - railEnd, child: pane),
            SizedBox(width: detailStart - paneEnd),
          ],
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeLeft: layout is TwoPaneLayout,
              child: detail,
            ),
          ),
        ],
      ),
    );
  }
}
