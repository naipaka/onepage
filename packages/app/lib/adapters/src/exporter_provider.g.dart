// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: duplicate_ignore, type=lint, implicit_dynamic_parameter, implicit_dynamic_type, implicit_dynamic_method, strict_raw_type

part of 'exporter_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// {@macro exporter.PdfExporter}

@ProviderFor(pdfExporter)
final pdfExporterProvider = PdfExporterProvider._();

/// {@macro exporter.PdfExporter}

final class PdfExporterProvider
    extends $FunctionalProvider<PdfExporter, PdfExporter, PdfExporter>
    with $Provider<PdfExporter> {
  /// {@macro exporter.PdfExporter}
  PdfExporterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pdfExporterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pdfExporterHash();

  @$internal
  @override
  $ProviderElement<PdfExporter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PdfExporter create(Ref ref) {
    return pdfExporter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PdfExporter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PdfExporter>(value),
    );
  }
}

String _$pdfExporterHash() => r'd056a7ca2715c06993e322b86b9ff6b7556ad123';

/// {@macro exporter.CsvExporter}

@ProviderFor(csvExporter)
final csvExporterProvider = CsvExporterProvider._();

/// {@macro exporter.CsvExporter}

final class CsvExporterProvider
    extends $FunctionalProvider<CsvExporter, CsvExporter, CsvExporter>
    with $Provider<CsvExporter> {
  /// {@macro exporter.CsvExporter}
  CsvExporterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'csvExporterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$csvExporterHash();

  @$internal
  @override
  $ProviderElement<CsvExporter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CsvExporter create(Ref ref) {
    return csvExporter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CsvExporter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CsvExporter>(value),
    );
  }
}

String _$csvExporterHash() => r'f67dec15148658514bbfe43ca65ded3300709421';

/// {@macro exporter.MarkdownExporter}

@ProviderFor(markdownExporter)
final markdownExporterProvider = MarkdownExporterProvider._();

/// {@macro exporter.MarkdownExporter}

final class MarkdownExporterProvider
    extends
        $FunctionalProvider<
          MarkdownExporter,
          MarkdownExporter,
          MarkdownExporter
        >
    with $Provider<MarkdownExporter> {
  /// {@macro exporter.MarkdownExporter}
  MarkdownExporterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'markdownExporterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$markdownExporterHash();

  @$internal
  @override
  $ProviderElement<MarkdownExporter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MarkdownExporter create(Ref ref) {
    return markdownExporter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MarkdownExporter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MarkdownExporter>(value),
    );
  }
}

String _$markdownExporterHash() => r'a204fc31f8ff2459461c54fa376fdcc9c68ed5a2';
