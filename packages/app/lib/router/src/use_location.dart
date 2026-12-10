import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

/// Returns the path of the page that the app shows, such as `/settings`, and
/// rebuilds the widget when it changes.
String useLocation() {
  final routerDelegate = GoRouter.of(useContext()).routerDelegate;
  return useListenableSelector(
    routerDelegate,
    () => routerDelegate.currentConfiguration.uri.path,
  );
}
