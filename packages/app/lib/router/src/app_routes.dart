import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../pages/pages.dart';
import 'app_page.dart';

part 'app_routes.g.dart';

/// {@template onepage.HomeRouteData}
/// Home route data.
/// {@endtemplate}
@TypedGoRoute<HomeRouteData>(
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
)
class HomeRouteData extends GoRouteData with $HomeRouteData {
  /// {@macro onepage.HomeRouteData}
  const new();

  /// The home route path.
  static const path = '/';

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return AppPage(
      key: state.pageKey,
      name: state.name ?? state.path,
      arguments: state.uri.queryParameters,
      restorationId: state.pageKey.value,
      child: build(context, state),
    );
  }

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const HomePage();
  }
}

/// {@template onepage.PaneRouteData}
/// Route data of a page that fills the pane of a divided window.
/// {@endtemplate}
abstract class PaneRouteData extends GoRouteData {
  /// {@macro onepage.PaneRouteData}
  const new();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return PanePage(
      key: state.pageKey,
      name: state.name ?? state.path,
      arguments: state.uri.queryParameters,
      restorationId: state.pageKey.value,
      location: state.matchedLocation,
      child: build(context, state),
    );
  }
}

/// {@template onepage.NotificationsRouteData}
/// Notifications route data.
/// {@endtemplate}
class NotificationsRouteData extends PaneRouteData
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
class PhotoRecoveryRouteData extends PaneRouteData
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
class BackupRouteData extends PaneRouteData with $BackupRouteData {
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
class ExportRouteData extends PaneRouteData with $ExportRouteData {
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
class SettingsRouteData extends PaneRouteData with $SettingsRouteData {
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
class HapticFeedbackRouteData extends PaneRouteData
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
class LicenseRouteData extends PaneRouteData with $LicenseRouteData {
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
class PackageLicenseRouteData extends PaneRouteData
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
