import 'package:gap/gap.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:theme/theme.dart';

import '../../adapters/adapters.dart';

/// {@template onepage.HapticFeedbackPage}
/// Haptic feedback settings page.
/// {@endtemplate}
class HapticFeedbackPage extends HookConsumerWidget {
  /// {@macro onepage.HapticFeedbackPage}
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textInputHapticEnabled = ref.watch(textInputHapticEnabledProvider);
    final textInputHapticEnabledNotifier = ref.watch(
      textInputHapticEnabledProvider.notifier,
    );
    final otherHapticEnabled = ref.watch(otherHapticEnabledProvider);
    final otherHapticEnabledNotifier = ref.watch(
      otherHapticEnabledProvider.notifier,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t.settings.hapticFeedback),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            const Gap(16),
            _HapticSettingsItem(
              title: context.t.settings.textInput,
              subtitle: context.t.settings.textInputDescription,
              value: textInputHapticEnabled,
              onChanged: (value) async {
                await textInputHapticEnabledNotifier.setEnabled(enabled: value);
              },
            ),
            const Gap(16),
            _HapticSettingsItem(
              title: context.t.settings.other,
              subtitle: context.t.settings.otherDescription,
              value: otherHapticEnabled,
              onChanged: (value) async {
                await otherHapticEnabledNotifier.setEnabled(enabled: value);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HapticSettingsItem extends ConsumerWidget {
  const new({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final haptics = ref.watch(hapticsProvider);
    final colorScheme = context.colorScheme;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BodyLargeText(title),
              const Gap(4),
              LabelSmallText(
                subtitle,
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ],
          ),
        ),
        const Gap(24),
        Switch.adaptive(
          value: value,
          onChanged: (value) {
            onChanged(value);
            haptics.toggleFeedback();
          },
          activeThumbColor: colorScheme.onPrimary,
          activeTrackColor: colorScheme.primary,
        ),
      ],
    );
  }
}
