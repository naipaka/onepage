import 'package:clock/clock.dart';
import 'package:gap/gap.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider_utils/provider_utils.dart';
import 'package:theme/theme.dart';
import 'package:widgets/widgets.dart';

import '../../app_asset.dart';
import '../../router/src/app_routes.dart';
import '../../untranslated_texts.dart';
import '../../widgets/widgets.dart';

/// {@template onepage.AppLicensePage}
/// License page to display the app and the packages it is built with.
/// {@endtemplate}
class AppLicensePage extends ConsumerWidget {
  /// {@macro onepage.AppLicensePage}
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final licenses = ref.watch(licensesProvider);

    final t = context.t;

    return Scaffold(
      appBar: AppBar(title: Text(t.license.title)),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: _AboutApp()),
            switch (licenses) {
              AsyncData(value: final licenses) => SliverList.builder(
                itemCount: licenses.packages.length,
                itemBuilder: (context, index) {
                  final package = licenses.packages[index];
                  return HapticNavigationListTile(
                    title: Text(package),
                    subtitle: Text(
                      t.license.count(
                        count: licenses.entriesOf(package).length,
                      ),
                    ),
                    onTap: () {
                      PackageLicenseRouteData(packageName: package).go(context);
                    },
                  );
                },
              ),
              AsyncError(:final error) => SliverToBoxAdapter(
                child: Center(child: BodyMediumText(error.toString())),
              ),
              AsyncLoading() => const SliverToBoxAdapter(
                child: centerLoadingIndicator,
              ),
            },
          ],
        ),
      ),
    );
  }
}

/// The name, icon, version, and copyright of the app.
class _AboutApp extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packageInfo = ref.watch(packageInfoProvider);

    final color = context.colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        children: [
          HeadlineSmallText(
            packageInfo.appName,
            color: color,
            textAlign: TextAlign.center,
          ),
          Image.asset(AppAsset.icon.path, width: 120, height: 120),
          BodyMediumText(
            packageInfo.version,
            color: color,
            textAlign: TextAlign.center,
          ),
          const Gap(18),
          BodySmallText(
            '© ${clock.now().year} ${context.t.organization}',
            color: color,
            textAlign: TextAlign.center,
          ),
          const Gap(18),
          BodyMediumText(
            UntranslatedTexts.poweredByFlutter,
            color: color,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
