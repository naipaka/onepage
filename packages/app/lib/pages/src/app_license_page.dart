import 'package:clock/clock.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider_utils/provider_utils.dart';
import 'package:theme/theme.dart';
import 'package:widgets/widgets.dart';

import '../../app_asset.dart';

/// {@template onepage.AppLicensePage}
/// License page to display the app license.
/// {@endtemplate}
class AppLicensePage extends HookConsumerWidget {
  /// {@macro onepage.AppLicensePage}
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packageInfo = ref.watch(packageInfoProvider);

    final licensePageKey = useMemoized(GlobalKey.new);
    final navigatorKey = useMemoized(GlobalKey<NavigatorState>.new);

    final t = context.t;
    final colorScheme = context.colorScheme;
    final theme = Theme.of(context);

    final now = clock.now();

    return Theme(
      data: theme.copyWith(
        cardColor: colorScheme.surface,
        textTheme: theme.textTheme.apply(
          bodyColor: colorScheme.onSurface,
        ),
      ),
      child: _PaneNavigator(
        navigatorKey: navigatorKey,
        child: LicensePage(
          key: licensePageKey,
          applicationName: packageInfo.appName,
          applicationVersion: packageInfo.version,
          applicationIcon: Image.asset(
            AppAsset.icon.path,
            width: 120,
            height: 120,
          ),
          applicationLegalese: '© ${now.year} ${t.organization}',
        ),
      ),
    );
  }
}

/// Gives [child] a navigator of its own in the pane, because [LicensePage]
/// shows a back button whenever its navigator can pop.
class _PaneNavigator extends StatelessWidget {
  const new({required this.navigatorKey, required this.child});

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (TwoPaneScope.of(context) == null) {
      return child;
    }
    return NavigatorPopHandler(
      onPopWithResult: (_) => navigatorKey.currentState?.maybePop(),
      child: Navigator(
        key: navigatorKey,
        pages: [MaterialPage<void>(child: child)],
        onDidRemovePage: (_) {},
      ),
    );
  }
}
