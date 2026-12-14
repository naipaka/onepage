import 'package:material_ui/material_ui.dart';

/// {@template onepage.RailDestinationPage}
/// A page that an item of the rail opens.
///
/// In the pane, the page switches at once with no back button, as the first
/// page of the pane.
/// {@endtemplate}
class RailDestinationPage<T> extends Page<T> {
  /// {@macro onepage.RailDestinationPage}
  const new({
    required super.key,
    required super.name,
    required super.arguments,
    required super.restorationId,
    required this.isInPane,
    required this.child,
  });

  /// Whether the page is shown in the pane of two panes.
  final bool isInPane;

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

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration {
    return _page.isInPane ? Duration.zero : super.transitionDuration;
  }

  @override
  Duration get reverseTransitionDuration {
    return _page.isInPane ? Duration.zero : super.reverseTransitionDuration;
  }

  @override
  bool get impliesAppBarDismissal {
    return !_page.isInPane && super.impliesAppBarDismissal;
  }

  @override
  bool get popGestureEnabled => !_page.isInPane && super.popGestureEnabled;

  @override
  Widget buildContent(BuildContext context) => _page.child;
}
