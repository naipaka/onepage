import 'package:gap/gap.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:theme/theme.dart';

import '../../adapters/adapters.dart';
import '../../app_asset.dart';
import '../../pages/pages.dart';
import '../../router/src/app_routes.dart';
import 'diary_controller.dart';

/// {@template onepage.NavigationPaneRail}
/// The items that switch the pane of a divided window.
/// {@endtemplate}
class NavigationPaneRail extends ConsumerWidget {
  /// {@macro onepage.NavigationPaneRail}
  const new({super.key, required this.location});

  /// The location of the page that the app shows, such as `/settings`.
  final String location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasPhotosToRecover = ref.watch(
      externalDiaryImagesProvider.select(
        (images) => images.value?.isNotEmpty ?? false,
      ),
    );

    final t = context.t;
    final colorScheme = context.colorScheme;

    bool isSelected(String itemLocation) {
      return location == itemLocation || location.startsWith('$itemLocation/');
    }

    return Material(
      color: colorScheme.surface,
      shape: Border(
        right: BorderSide(color: colorScheme.onSurface.withValues(alpha: 0.15)),
      ),
      child: SafeArea(
        right: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Image.asset(AppAsset.icon.path, width: 40, height: 40),
              const Gap(24),
              _RailItem(
                icon: Icons.calendar_month_outlined,
                label: t.home.calendar,
                selected: location == const HomeRouteData().location,
                onTap: () => const HomeRouteData().go(context),
              ),
              const Gap(10),
              _RailItem(
                icon: Icons.search,
                label: t.home.search,
                selected: false,
                onTap: () async {
                  final selectedDate = await SearchDiaryDialog.show(context);
                  if (!context.mounted || selectedDate == null) {
                    return;
                  }
                  await DefaultDiaryController.of(context).jumpTo(selectedDate);
                },
              ),
              const Gap(10),
              _RailItem(
                icon: Icons.notifications_outlined,
                label: t.home.notifications,
                selected: isSelected(const NotificationsRouteData().location),
                onTap: () => const NotificationsRouteData().go(context),
              ),
              const Gap(10),
              _RailItem(
                icon: Icons.backup_outlined,
                label: t.home.backup,
                selected: isSelected(const BackupRouteData().location),
                onTap: () => const BackupRouteData().go(context),
              ),
              const Gap(10),
              if (hasPhotosToRecover) ...[
                _RailItem(
                  icon: Icons.photo_library_outlined,
                  label: t.photoRecovery.title,
                  selected: isSelected(const PhotoRecoveryRouteData().location),
                  onTap: () => const PhotoRecoveryRouteData().go(context),
                ),
                const Gap(10),
              ],
              _RailItem(
                icon: Icons.picture_as_pdf_outlined,
                label: t.home.export,
                selected: isSelected(const ExportRouteData().location),
                onTap: () => const ExportRouteData().go(context),
              ),
              const Gap(10),
              _RailItem(
                icon: Icons.settings_outlined,
                label: t.home.settings,
                selected: isSelected(const SettingsRouteData().location),
                onTap: () => const SettingsRouteData().go(context),
              ),
              const Gap(10),
              _RailItem(
                icon: Icons.description_outlined,
                label: t.home.license,
                selected: isSelected(const LicenseRouteData().location),
                onTap: () => const LicenseRouteData().go(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RailItem extends ConsumerWidget {
  const new({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final haptics = ref.watch(hapticsProvider);

    final colorScheme = context.colorScheme;
    final color = selected ? colorScheme.primary : colorScheme.onSurface;

    return MergeSemantics(
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: () {
            haptics.navigationFeedback();
            onTap();
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Icon(icon, color: color),
                const Gap(8),
                LabelSmallText(
                  label,
                  color: color,
                  fontWeight: FontWeight.w400,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
