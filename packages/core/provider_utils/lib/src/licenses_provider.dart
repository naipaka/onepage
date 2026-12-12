import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'licenses_provider.g.dart';

/// {@template provider_utils.Licenses}
/// The licenses of the packages the app is built with, by package.
/// {@endtemplate}
@immutable
class Licenses {
  /// Collects [entries] by package.
  ///
  /// The package of the first entry, which is the app itself, comes first,
  /// and the other packages follow in alphabetical order regardless of case.
  factory fromEntries(List<LicenseEntry> entries) {
    final entriesByPackage = <String, List<LicenseEntry>>{};
    for (final entry in entries) {
      for (final package in entry.packages) {
        (entriesByPackage[package] ??= []).add(entry);
      }
    }
    final firstPackage = entriesByPackage.keys.firstOrNull;
    final packages = entriesByPackage.keys.toList()
      ..sort((a, b) {
        if (a == firstPackage) {
          return -1;
        }
        if (b == firstPackage) {
          return 1;
        }
        return a.toLowerCase().compareTo(b.toLowerCase());
      });
    return ._(packages: packages, entriesByPackage: entriesByPackage);
  }

  const new _({required this.packages, required this._entriesByPackage});

  /// The names of the packages, in the order to show them.
  final List<String> packages;

  final Map<String, List<LicenseEntry>> _entriesByPackage;

  /// The licenses of [package], or none for a package the app is not built
  /// with.
  List<LicenseEntry> entriesOf(String package) {
    return _entriesByPackage[package] ?? const [];
  }
}

/// The licenses of the packages the app is built with, from
/// [LicenseRegistry].
@Riverpod(keepAlive: true)
Future<Licenses> licenses(Ref ref) async {
  final entries = await LicenseRegistry.licenses.toList();
  return Licenses.fromEntries(entries);
}

/// The paragraphs of each license of [package].
///
/// Each license is split into paragraphs in a task of its own between
/// frames, so that a long license does not stop the animations.
@riverpod
Future<List<List<LicenseParagraph>>> licenseParagraphs(
  Ref ref,
  String package,
) async {
  final licenses = await ref.watch(licensesProvider.future);
  return [
    for (final entry in licenses.entriesOf(package))
      await SchedulerBinding.instance.scheduleTask(
        entry.paragraphs.toList,
        Priority.animation,
      ),
  ];
}
