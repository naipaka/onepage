import 'dart:io';

import 'package:pub_semver/pub_semver.dart';
import 'package:yaml/yaml.dart';
import 'package:yaml_edit/yaml_edit.dart';

import 'release_exception.dart';

/// {@template app_release.AppVersion}
/// The version and the build number of the app, written as `1.2.3+4` in
/// `pubspec.yaml`.
///
/// Flutter uses the build number as the `versionCode` of Android and the
/// `CFBundleVersion` of iOS, so one build number is shared by both stores.
/// {@endtemplate}
final class AppVersion {
  /// {@macro app_release.AppVersion}
  const new({required this.version, required this.buildNumber});

  /// {@macro app_release.AppVersion}
  ///
  /// Parses [text] in the form `1.2.3+4`.
  factory parse(String text) {
    final match = _pattern.firstMatch(text);
    if (match == null) {
      throw ReleaseException(
        'The version must be in the form 1.0.0+1, but it is: $text',
      );
    }
    return AppVersion(
      version: Version.parse(match[1]!),
      buildNumber: int.parse(match[2]!),
    );
  }

  static final _pattern = RegExp(r'^(\d+\.\d+\.\d+)\+(\d+)$');

  /// The version that users see, such as `1.2.3`.
  final Version version;

  /// The number that tells the builds apart, which goes up by one for every
  /// release build.
  final int buildNumber;

  @override
  String toString() => '$version+$buildNumber';
}

/// {@template app_release.PubspecFile}
/// The `pubspec.yaml` of the app, which holds its [AppVersion].
/// {@endtemplate}
final class PubspecFile {
  /// {@macro app_release.PubspecFile}
  const new(this.file);

  /// The `pubspec.yaml` file.
  final File file;

  /// Reads the version of the app.
  AppVersion readVersion() {
    final yaml = loadYaml(file.readAsStringSync());
    final version = yaml is YamlMap ? yaml['version'] : null;
    if (version is! String) {
      throw ReleaseException('${file.path} has no version.');
    }
    return AppVersion.parse(version);
  }

  /// Writes [version] as the version of the app, keeping the rest of the file.
  void writeVersion(AppVersion version) {
    final editor = YamlEditor(file.readAsStringSync())
      ..update(['version'], version.toString());
    file.writeAsStringSync(editor.toString());
  }
}
