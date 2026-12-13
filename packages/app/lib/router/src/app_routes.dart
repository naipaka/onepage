import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:widgets/widgets.dart';

import '../../pages/pages.dart';
import '../../widgets/widgets.dart';
import 'rail_destination_page.dart';

part 'app_routes.g.dart';

/// The diary, which moves between the page of the home route in a single pane
/// and the right of the window in two panes.
final _diaryKey = GlobalKey(debugLabel: 'diary');

/// {@template onepage.AppShellRouteData}
/// Route data of the frame around the pages: the rail, the pane, and the
/// diary in two panes.
/// {@endtemplate}
@TypedShellRoute<AppShellRouteData>(
  routes: [
    TypedGoRoute<HomeRouteData>(
      path: HomeRouteData.path,
      routes: [
        TypedGoRoute<NotificationsRouteData>(
          path: NotificationsRouteData.path,
        ),
        TypedGoRoute<BackupRouteData>(
          path: BackupRouteData.path,
        ),
        TypedGoRoute<PhotoRecoveryRouteData>(
          path: PhotoRecoveryRouteData.path,
        ),
        TypedGoRoute<ExportRouteData>(
          path: ExportRouteData.path,
        ),
        TypedGoRoute<SettingsRouteData>(
          path: SettingsRouteData.path,
          routes: [
            TypedGoRoute<HapticFeedbackRouteData>(
              path: HapticFeedbackRouteData.path,
            ),
          ],
        ),
        TypedGoRoute<LicenseRouteData>(
          path: LicenseRouteData.path,
          routes: [
            TypedGoRoute<PackageLicenseRouteData>(
              path: PackageLicenseRouteData.path,
            ),
          ],
        ),
      ],
    ),
  ],
)
class AppShellRouteData extends ShellRouteData {
  /// {@macro onepage.AppShellRouteData}
  const new();

  @override
  Widget builder(BuildContext context, GoRouterState state, Widget navigator) {
    return DefaultDiaryController(
      child: AdaptiveScaffold(
        rail: NavigationPaneRail(location: state.uri.path),
        pane: navigator,
        detail: HomePage(key: _diaryKey),
      ),
    );
  }
}

/// {@template onepage.HomeRouteData}
/// Home route data.
/// {@endtemplate}
class HomeRouteData extends GoRouteData with $HomeRouteData {
  /// {@macro onepage.HomeRouteData}
  const new();

  /// The home route path.
  static const path = '/';

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return switch (AdaptiveLayoutScope.of(context)) {
      SinglePaneLayout() => HomePage(key: _diaryKey),
      TwoPaneLayout() => const CalendarPage(),
    };
  }
}

/// {@template onepage.RailDestinationRouteData}
/// Route data of a page that an item of the rail opens.
/// {@endtemplate}
abstract class RailDestinationRouteData extends GoRouteData {
  /// {@macro onepage.RailDestinationRouteData}
  const new();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return RailDestinationPage(
      key: state.pageKey,
      name: state.name ?? state.path,
      arguments: state.uri.queryParameters,
      restorationId: state.pageKey.value,
      isInPane: AdaptiveLayoutScope.of(context) is TwoPaneLayout,
      child: build(context, state),
    );
  }
}

/// {@template onepage.NotificationsRouteData}
/// Notifications route data.
/// {@endtemplate}
class NotificationsRouteData extends RailDestinationRouteData
    with $NotificationsRouteData {
  /// {@macro onepage.NotificationsRouteData}
  const new();

  /// The notifications route path.
  static const path = 'notifications';

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const NotificationsPage();
  }
}

/// {@template onepage.PhotoRecoveryRouteData}
/// Photo recovery route data.
/// {@endtemplate}
class PhotoRecoveryRouteData extends RailDestinationRouteData
    with $PhotoRecoveryRouteData {
  /// {@macro onepage.PhotoRecoveryRouteData}
  const new({this.imageId});

  /// The route path.
  static const path = 'photo-recovery';

  /// The diary image the page was opened from.
  final int? imageId;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return PhotoRecoveryPage(imageId: imageId);
  }
}

/// {@template onepage.BackupRouteData}
/// Backup route data.
/// {@endtemplate}
class BackupRouteData extends RailDestinationRouteData with $BackupRouteData {
  /// {@macro onepage.BackupRouteData}
  const new();

  /// The backup route path.
  static const path = 'backup';

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const BackupPage();
  }
}

/// {@template onepage.ExportRouteData}
/// Export route data.
/// {@endtemplate}
class ExportRouteData extends RailDestinationRouteData with $ExportRouteData {
  /// {@macro onepage.ExportRouteData}
  const new();

  /// The export route path.
  static const path = 'export';

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const ExportPage();
  }
}

/// {@template onepage.SettingsRouteData}
/// Settings route data.
/// {@endtemplate}
class SettingsRouteData extends RailDestinationRouteData
    with $SettingsRouteData {
  /// {@macro onepage.SettingsRouteData}
  const new();

  /// The settings route path.
  static const path = 'settings';

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const SettingsPage();
  }
}

/// {@template onepage.HapticFeedbackRouteData}
/// Haptic feedback route data.
/// {@endtemplate}
class HapticFeedbackRouteData extends GoRouteData
    with $HapticFeedbackRouteData {
  /// {@macro onepage.HapticFeedbackRouteData}
  const new();

  /// The haptic feedback route path.
  static const path = 'haptic-feedback';

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const HapticFeedbackPage();
  }
}

/// {@template onepage.LicenseRouteData}
/// License route data.
/// {@endtemplate}
class LicenseRouteData extends RailDestinationRouteData with $LicenseRouteData {
  /// {@macro onepage.LicenseRouteData}
  const new();

  /// The license route path.
  static const path = 'license';

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const AppLicensePage();
  }
}

/// {@template onepage.PackageLicenseRouteData}
/// Route data of the licenses of a package.
/// {@endtemplate}
class PackageLicenseRouteData extends GoRouteData
    with $PackageLicenseRouteData {
  /// {@macro onepage.PackageLicenseRouteData}
  const new({required this.packageName});

  /// The route path.
  static const path = ':packageName';

  /// The name of the package.
  final String packageName;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return PackageLicensePage(packageName: packageName);
  }
}
