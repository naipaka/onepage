import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider_utils/provider_utils.dart';
import 'package:theme/theme.dart';
import 'package:widgets/widgets.dart';

/// {@template onepage.PackageLicensePage}
/// Page to display the licenses of a package the app is built with.
/// {@endtemplate}
class PackageLicensePage extends ConsumerWidget {
  /// {@macro onepage.PackageLicensePage}
  const new({super.key, required this.packageName});

  /// The name of the package.
  final String packageName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final licenses = ref.watch(licensesProvider);
    final licenseParagraphs = ref.watch(
      licenseParagraphsProvider(packageName),
    );

    final localizations = MaterialLocalizations.of(context);
    final textTheme = context.textTheme;
    final color = context.colorScheme.onSurface;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(packageName),
            if (licenses.value case final licenses?)
              Text(
                localizations.licensesPackageDetailText(
                  licenses.entriesOf(packageName).length,
                ),
                style: textTheme.titleSmall?.copyWith(color: color),
              ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            ...licenseParagraphs.when(
              data: (licenses) => [
                for (final paragraphs in licenses) ...[
                  const Padding(
                    padding: EdgeInsets.all(18),
                    child: Divider(),
                  ),
                  for (final paragraph in paragraphs)
                    if (paragraph.indent == LicenseParagraph.centeredIndent)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: BodySmallText(
                          paragraph.text,
                          color: color,
                          textAlign: TextAlign.center,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    else
                      Padding(
                        padding: EdgeInsetsDirectional.only(
                          top: 8,
                          start: 16.0 * paragraph.indent,
                        ),
                        child: BodySmallText(paragraph.text, color: color),
                      ),
                ],
              ],
              error: (error, _) => [
                Center(child: BodyMediumText(error.toString())),
              ],
              loading: () => [
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: centerLoadingIndicator,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
