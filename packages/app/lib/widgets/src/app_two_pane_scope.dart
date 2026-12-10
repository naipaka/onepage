import 'package:material_ui/material_ui.dart';
import 'package:widgets/widgets.dart';

/// {@template onepage.AppTwoPaneScope}
/// Shows the rail, the pane, and the diary side by side in a wide window.
///
/// The height is larger than that of a phone in landscape, which shows the
/// same screens as a phone in portrait.
/// {@endtemplate}
class AppTwoPaneScope extends StatelessWidget {
  /// {@macro onepage.AppTwoPaneScope}
  const new({super.key, required this.child});

  /// The widget below this widget in the tree.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TwoPaneScope(
      railWidth: 88,
      // Seven days of 48 in the calendar, and a padding of 16 on both sides.
      paneWidth: 368,
      minPaneWidth: 320,
      minDetailWidth: 360,
      minHeight: 480,
      child: child,
    );
  }
}
