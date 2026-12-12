import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:theme/theme.dart';
import 'package:widgets/widgets.dart';

/// {@template onepage.AppPage}
/// A page that fills the window.
///
/// While the window is divided into panes, the page stays still when a
/// [PanePage] opens over it.
/// {@endtemplate}
class AppPage<T> extends Page<T> {
  /// {@macro onepage.AppPage}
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
  Route<T> createRoute(BuildContext context) => _AppPageRoute(page: this);
}

/// {@template onepage.PanePage}
/// A page that fills the pane while the window is divided into panes, and the
/// window otherwise.
/// {@endtemplate}
class PanePage<T> extends AppPage<T> {
  /// {@macro onepage.PanePage}
  const new({
    required super.key,
    required super.name,
    required super.arguments,
    required super.restorationId,
    required super.child,
    required this.location,
  });

  /// The location of the page, such as `/settings/haptic-feedback`.
  final String location;

  @override
  Route<T> createRoute(BuildContext context) => _PanePageRoute(page: this);
}

class _AppPageRoute<T> extends PageRoute<T>
    with MaterialRouteTransitionMixin<T> {
  new({required AppPage<T> page}) : super(settings: page);

  AppPage<T> get _page => settings as AppPage<T>;

  @override
  bool get maintainState => true;

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return super.buildTransitions(
      context,
      animation,
      switch (AdaptiveLayoutScope.of(context)) {
        SinglePaneLayout() => secondaryAnimation,
        TwoPaneLayout() => kAlwaysDismissedAnimation,
      },
      child,
    );
  }
}

class _PanePageRoute<T> extends PageRoute<T>
    with MaterialRouteTransitionMixin<T> {
  new({required PanePage<T> page}) : super(settings: page);

  PanePage<T> get _page => settings as PanePage<T>;

  /// Whether the route is drawn in the pane.
  ///
  /// The navigator depends on the layout from [install] on, and calls
  /// [changedExternalState] when the layout changes.
  bool _isInPane = false;

  /// The location of the page below in the pane, or an empty string when the
  /// page is opened from the rail.
  String get _parentLocation {
    return _page.location.substring(0, _page.location.lastIndexOf('/'));
  }

  bool get _isOpenedFromRail => _parentLocation.isEmpty;

  @override
  bool get maintainState => true;

  @override
  bool get opaque => !_isInPane;

  @override
  void install() {
    _isInPane = AdaptiveLayoutScope.of(navigator!.context) is TwoPaneLayout;
    super.install();
  }

  @override
  void changedExternalState() {
    _isInPane = AdaptiveLayoutScope.of(navigator!.context) is TwoPaneLayout;
    if (animation!.isCompleted) {
      overlayEntries.first.opaque = opaque;
    }
    super.changedExternalState();
  }

  @override
  Duration get transitionDuration {
    return _isInPane && _isOpenedFromRail
        ? Duration.zero
        : super.transitionDuration;
  }

  @override
  Duration get reverseTransitionDuration {
    if (!_isInPane) {
      return super.reverseTransitionDuration;
    }
    // The rail moves past the page below, and the back button moves to it.
    final location = GoRouter.of(
      navigator!.context,
    ).routerDelegate.currentConfiguration.uri.path;
    return !_isOpenedFromRail && location.startsWith(_parentLocation)
        ? super.reverseTransitionDuration
        : Duration.zero;
  }

  @override
  bool get impliesAppBarDismissal {
    return !(_isInPane && _isOpenedFromRail) && super.impliesAppBarDismissal;
  }

  @override
  bool get popGestureEnabled {
    return !(_isInPane && _isOpenedFromRail) && super.popGestureEnabled;
  }

  @override
  Widget buildModalBarrier() {
    return _isInPane ? const SizedBox.shrink() : super.buildModalBarrier();
  }

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final transitions = super.buildTransitions(
      context,
      animation,
      secondaryAnimation,
      child,
    );
    return switch (AdaptiveLayoutScope.of(context)) {
      SinglePaneLayout() => transitions,
      TwoPaneLayout(:final railEnd, :final paneEnd) => Padding(
        padding: EdgeInsets.only(left: railEnd),
        child: Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: paneEnd - railEnd,
            child: ClipRect(
              child: ExcludeSemantics(
                excluding: !isCurrent,
                child: PaneContent(child: transitions),
              ),
            ),
          ),
        ),
      ),
    };
  }
}

/// {@template onepage.PaneContent}
/// Adapts a page to the pane of a divided window.
///
/// The pane has nothing to avoid on its left and right, and the snack bars
/// of the app stay on the diary.
/// {@endtemplate}
class PaneContent extends StatelessWidget {
  /// {@macro onepage.PaneContent}
  const new({super.key, required this.child});

  /// The content of the pane.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Semantics(
      container: true,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(
            right: BorderSide(
              color: colorScheme.onSurface.withValues(alpha: 0.15),
            ),
          ),
        ),
        child: MediaQuery.removePadding(
          context: context,
          removeLeft: true,
          removeRight: true,
          child: ScaffoldMessenger(child: child),
        ),
      ),
    );
  }
}
