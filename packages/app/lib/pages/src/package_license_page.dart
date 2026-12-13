import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:i18n/i18n.dart';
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

    final t = context.t;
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
                t.license.count(count: licenses.entriesOf(packageName).length),
                style: textTheme.titleSmall?.copyWith(color: color),
              ),
          ],
        ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              sliver: switch (licenseParagraphs) {
                AsyncData(value: final licenses) => _SliverLicenseParagraphs(
                  licenses: licenses,
                  color: color,
                ),
                AsyncError(:final error) => SliverToBoxAdapter(
                  child: Center(child: BodyMediumText(error.toString())),
                ),
                AsyncLoading() => const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: centerLoadingIndicator,
                  ),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// The paragraphs of all the licenses in one list, with a line above each
/// license.
class _SliverLicenseParagraphs extends StatelessWidget {
  const new({required this.licenses, required this.color});

  final List<List<LicenseParagraph>> licenses;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final paragraphs = licenses.expand((license) => license.indexed).toList();
    return SliverList.builder(
      itemCount: paragraphs.length,
      itemBuilder: (context, index) {
        final (indexInLicense, paragraph) = paragraphs[index];
        final text = _LicenseParagraph(paragraph: paragraph, color: color);
        if (indexInLicense > 0) {
          return text;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(padding: EdgeInsets.all(18), child: Divider()),
            text,
          ],
        );
      },
    );
  }
}

/// A paragraph of a license, centered and bold for a heading, and indented
/// otherwise.
class _LicenseParagraph extends StatelessWidget {
  const new({required this.paragraph, required this.color});

  final LicenseParagraph paragraph;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (paragraph.indent == LicenseParagraph.centeredIndent) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: BodySmallText(
          paragraph.text,
          color: color,
          textAlign: TextAlign.center,
          fontWeight: FontWeight.bold,
        ),
      );
    }
    return Padding(
      padding: EdgeInsetsDirectional.only(
        top: 8,
        start: 16.0 * paragraph.indent,
      ),
      child: BodySmallText(paragraph.text, color: color),
    );
  }
}
