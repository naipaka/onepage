import 'package:widgets/widgets.dart';

/// The sizes of the rail, the pane, and the diary of the app.
///
/// A window lower than [AdaptiveLayoutSizes.minHeight], such as a phone in
/// landscape, shows the same screens as a phone in portrait.
const appLayoutSizes = AdaptiveLayoutSizes(
  railWidth: 88,
  // Seven days of 48 in the calendar, and a padding of 16 on both sides.
  paneWidth: 368,
  minPaneWidth: 320,
  minDetailWidth: 360,
  minHeight: 480,
);
