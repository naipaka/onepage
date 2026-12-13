import 'package:material_ui/material_ui.dart';
import 'package:widgets/widgets.dart';

/// {@template onepage.RailDestinationPage}
/// A page that an item of the rail opens.
///
/// In two panes, the page switches at once with no back button, as the
/// first page of the pane.
/// {@endtemplate}
class RailDestinationPage<T> extends Page<T> {
  /// {@macro onepage.RailDestinationPage}
  const new({
    required super.key,
    required super.name,
    required super.arguments,
    required super.restorationId,
    required this.child,
  });

  /// The content of the page.
  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) =>
      _RailDestinationRoute(page: this);
}

class _RailDestinationRoute<T> extends PageRoute<T>
    with MaterialRouteTransitionMixin<T> {
  new({required RailDestinationPage<T> page}) : super(settings: page);

  RailDestinationPage<T> get _page => settings as RailDestinationPage<T>;

  /// Whether the window is divided into two panes.
  ///
  /// The navigator depends on the layout from [install] on, and calls
  /// [changedExternalState] when the layout changes.
  bool _isTwoPane = false;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration {
    return _isTwoPane ? Duration.zero : super.transitionDuration;
  }

  @override
  Duration get reverseTransitionDuration {
    return _isTwoPane ? Duration.zero : super.reverseTransitionDuration;
  }

  @override
  bool get impliesAppBarDismissal {
    return !_isTwoPane && super.impliesAppBarDismissal;
  }

  @override
  bool get popGestureEnabled => !_isTwoPane && super.popGestureEnabled;

  @override
  void install() {
    _isTwoPane = AdaptiveLayoutScope.of(navigator!.context) is TwoPaneLayout;
    super.install();
  }

  @override
  void changedExternalState() {
    _isTwoPane = AdaptiveLayoutScope.of(navigator!.context) is TwoPaneLayout;
    super.changedExternalState();
  }

  @override
  Widget buildContent(BuildContext context) => _page.child;
}
