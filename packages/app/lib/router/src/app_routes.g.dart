// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: duplicate_ignore, type=lint, implicit_dynamic_parameter, implicit_dynamic_type, implicit_dynamic_method, strict_raw_type

part of 'app_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$appShellRouteData];

RouteBase get $appShellRouteData => ShellRouteData.$route(
  factory: $AppShellRouteDataExtension._fromState,
  routes: [
    GoRouteData.$route(
      path: '/',
      hasOverriddenOnExit: false,
      factory: $HomeRouteData._fromState,
      routes: [
        GoRouteData.$route(
          path: 'notifications',
          hasOverriddenOnExit: false,
          factory: $NotificationsRouteData._fromState,
        ),
        GoRouteData.$route(
          path: 'backup',
          hasOverriddenOnExit: false,
          factory: $BackupRouteData._fromState,
        ),
        GoRouteData.$route(
          path: 'photo-recovery',
          hasOverriddenOnExit: false,
          factory: $PhotoRecoveryRouteData._fromState,
        ),
        GoRouteData.$route(
          path: 'export',
          hasOverriddenOnExit: false,
          factory: $ExportRouteData._fromState,
        ),
        GoRouteData.$route(
          path: 'settings',
          hasOverriddenOnExit: false,
          factory: $SettingsRouteData._fromState,
          routes: [
            GoRouteData.$route(
              path: 'haptic-feedback',
              hasOverriddenOnExit: false,
              factory: $HapticFeedbackRouteData._fromState,
            ),
          ],
        ),
        GoRouteData.$route(
          path: 'license',
          hasOverriddenOnExit: false,
          factory: $LicenseRouteData._fromState,
          routes: [
            GoRouteData.$route(
              path: ':packageName',
              hasOverriddenOnExit: false,
              factory: $PackageLicenseRouteData._fromState,
            ),
          ],
        ),
      ],
    ),
  ],
);

extension $AppShellRouteDataExtension on AppShellRouteData {
  static AppShellRouteData _fromState(GoRouterState state) =>
      const AppShellRouteData();
}

mixin $HomeRouteData on GoRouteData {
  static HomeRouteData _fromState(GoRouterState state) => const HomeRouteData();

  @override
  String get location => GoRouteData.$location('/');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $NotificationsRouteData on GoRouteData {
  static NotificationsRouteData _fromState(GoRouterState state) =>
      const NotificationsRouteData();

  @override
  String get location => GoRouteData.$location('/notifications');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $BackupRouteData on GoRouteData {
  static BackupRouteData _fromState(GoRouterState state) =>
      const BackupRouteData();

  @override
  String get location => GoRouteData.$location('/backup');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $PhotoRecoveryRouteData on GoRouteData {
  static PhotoRecoveryRouteData _fromState(GoRouterState state) =>
      PhotoRecoveryRouteData(
        imageId: _$convertMapValue(
          'image-id',
          state.uri.queryParameters,
          int.tryParse,
        ),
      );

  PhotoRecoveryRouteData get _self => this as PhotoRecoveryRouteData;

  @override
  String get location => GoRouteData.$location(
    '/photo-recovery',
    queryParams: {
      if (_self.imageId != null) 'image-id': _self.imageId!.toString(),
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ExportRouteData on GoRouteData {
  static ExportRouteData _fromState(GoRouterState state) =>
      const ExportRouteData();

  @override
  String get location => GoRouteData.$location('/export');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $SettingsRouteData on GoRouteData {
  static SettingsRouteData _fromState(GoRouterState state) =>
      const SettingsRouteData();

  @override
  String get location => GoRouteData.$location('/settings');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $HapticFeedbackRouteData on GoRouteData {
  static HapticFeedbackRouteData _fromState(GoRouterState state) =>
      const HapticFeedbackRouteData();

  @override
  String get location => GoRouteData.$location('/settings/haptic-feedback');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $LicenseRouteData on GoRouteData {
  static LicenseRouteData _fromState(GoRouterState state) =>
      const LicenseRouteData();

  @override
  String get location => GoRouteData.$location('/license');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $PackageLicenseRouteData on GoRouteData {
  static PackageLicenseRouteData _fromState(GoRouterState state) =>
      PackageLicenseRouteData(
        packageName: state.pathParameters['packageName']!,
      );

  PackageLicenseRouteData get _self => this as PackageLicenseRouteData;

  @override
  String get location => GoRouteData.$location(
    '/license/${Uri.encodeComponent(_self.packageName)}',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

T? _$convertMapValue<T>(
  String key,
  Map<String, String> map,
  T? Function(String) converter,
) {
  final value = map[key];
  return value == null ? null : converter(value);
}
