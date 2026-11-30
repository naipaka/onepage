import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgets/widgets.dart';

import '../../adapters/adapters.dart';
import '../../router/router.dart';

/// {@template onepage.AutomaticPhotoRecovery}
/// Recovers photos automatically for each database, and reminds the user
/// about the photos that remain.
/// {@endtemplate}
class AutomaticPhotoRecovery extends HookConsumerWidget {
  /// {@macro onepage.AutomaticPhotoRecovery}
  const new({super.key, required this.child});

  /// The widget below this widget in the tree.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dbClient = ref.watch(dbClientProvider);
    final photoRecoveryNotifier = ref.watch(photoRecoveryProvider.notifier);
    final router = ref.watch(routerProvider);

    // Runs for each database, so that restored photos are recovered too.
    useEffect(() {
      Future<void> recoverAndRemind() async {
        final shouldRemind = await photoRecoveryNotifier.recoverAutomatically();
        if (!shouldRemind || !context.mounted) {
          return;
        }
        final t = context.t;
        showActionSnackBar(
          context,
          message: t.photoRecovery.banner,
          actionLabel: t.photoRecovery.remind,
          onAction: () {
            router.go(const PhotoRecoveryRouteData().location);
          },
        );
      }

      // Riverpod does not allow changing a provider during a build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          unawaited(recoverAndRemind());
        }
      });
      return null;
    }, [dbClient]);

    return child;
  }
}
