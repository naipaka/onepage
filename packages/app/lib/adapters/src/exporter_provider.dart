import 'package:exporter/exporter.dart';
import 'package:i18n/i18n.dart';
import 'package:provider_utils/provider_utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'exporter_provider.g.dart';

/// {@macro exporter.PdfExporter}
@riverpod
PdfExporter pdfExporter(Ref ref) {
  final packageInfo = ref.watch(packageInfoProvider);
  return PdfExporter(
    packageInfo: packageInfo,
    locale: t.$meta.locale.languageCode,
    noEntryText: t.export.noEntry,
  );
}

/// {@macro exporter.CsvExporter}
@riverpod
CsvExporter csvExporter(Ref ref) {
  final packageInfo = ref.watch(packageInfoProvider);
  return CsvExporter(packageInfo: packageInfo);
}

/// {@macro exporter.MarkdownExporter}
@riverpod
MarkdownExporter markdownExporter(Ref ref) {
  final packageInfo = ref.watch(packageInfoProvider);
  return MarkdownExporter(
    packageInfo: packageInfo,
    locale: t.$meta.locale.languageCode,
    noEntryText: t.export.noEntry,
    exportedFromText: t.export.exportedFrom,
  );
}
