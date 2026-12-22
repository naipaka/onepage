import 'package:material_ui/material_ui.dart';

/// {@template widgets.TrailingFade}
/// Fades the right edge of a horizontal scrollable while more content follows.
/// {@endtemplate}
class TrailingFade extends StatefulWidget {
  /// {@macro widgets.TrailingFade}
  const new({super.key, required this.child});

  /// The horizontal scrollable.
  final Widget child;

  @override
  State<TrailingFade> createState() => _TrailingFadeState();
}

class _TrailingFadeState extends State<TrailingFade> {
  bool _hasMore = false;

  @override
  Widget build(BuildContext context) {
    // The mask uses only the opacity of the color.
    final opaqueColor = Theme.of(context).colorScheme.onSurface;

    return NotificationListener<Notification>(
      onNotification: (notification) {
        final metrics = switch (notification) {
          ScrollNotification(:final metrics) ||
          ScrollMetricsNotification(:final metrics) => metrics,
          _ => null,
        };
        if (metrics != null) {
          final hasMore = metrics.extentAfter > 0;
          if (hasMore != _hasMore) {
            setState(() {
              _hasMore = hasMore;
            });
          }
        }
        return false;
      },
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) {
          return LinearGradient(
            colors: [
              opaqueColor,
              opaqueColor,
              if (_hasMore) Colors.transparent else opaqueColor,
            ],
            stops: const [0, 0.85, 1],
          ).createShader(bounds);
        },
        child: widget.child,
      ),
    );
  }
}
