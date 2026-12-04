import 'dart:io';

import 'package:path/path.dart' as p;

import '../app_version.dart';
import '../process_runner.dart';
import '../release_exception.dart';
import '../release_notes.dart';
import 'android_manifest.dart';
import 'google_play_publisher.dart';

/// {@template app_release.AndroidRelease}
/// Builds the Android App Bundle and releases it on Google Play.
///
/// The app bundle carries the native debug symbols and the R8 mapping, which
/// Google Play reads from it, so they are not uploaded apart.
/// {@endtemplate}
final class AndroidRelease {
  /// {@macro app_release.AndroidRelease}
  const new({
    required this.appDirectory,
    required this.dartDefineFile,
    required this.publisher,
    required this.processRunner,
    required this.flutter,
    required this.log,
  });

  /// The folder of the Flutter app.
  final Directory appDirectory;

  /// The `--dart-define-from-file` of the release build, relative to
  /// [appDirectory].
  final String dartDefineFile;

  /// Uploads and releases the app bundle.
  final GooglePlayPublisher publisher;

  /// Runs the external commands.
  final ProcessRunner processRunner;

  /// The path of the `flutter` command.
  final String flutter;

  /// Prints a line of progress.
  final void Function(String message) log;

  /// Builds and releases the version in `pubspec.yaml`.
  Future<void> run() async {
    final version = PubspecFile(
      File(p.join(appDirectory.path, 'pubspec.yaml')),
    ).readVersion();
    final notesByLocale = _notes(version.buildNumber);

    log('Building the app bundle of $version...');
    await processRunner.stream(flutter, [
      'build',
      'appbundle',
      '--release',
      '--dart-define-from-file=$dartDefineFile',
    ], workingDirectory: appDirectory.path);
    final bundle = File(
      p.join(
        appDirectory.path,
        'build',
        'app',
        'outputs',
        'bundle',
        'release',
        'app-release.aab',
      ),
    );
    final manifest = await processRunner.captureBytes('unzip', [
      '-p',
      bundle.path,
      'base/manifest/AndroidManifest.xml',
    ]);

    await publisher.publish(
      packageName: AndroidManifest(manifest).packageName,
      bundle: bundle,
      versionCode: version.buildNumber,
      versionName: '${version.version}',
      notesByLocale: notesByLocale,
    );
    log('Sent $version to Google Play for review.');
  }

  Map<String, String> _notes(int buildNumber) {
    final releaseNotes = ReleaseNotes(
      Directory(p.join(appDirectory.path, 'metadata')),
    );
    final locales = releaseNotes.googlePlayLocales;
    if (locales.isEmpty) {
      throw ReleaseException(
        '${releaseNotes.directory.path} has no Google Play locale.',
      );
    }
    return {
      for (final locale in locales)
        locale:
            releaseNotes.readGooglePlay(locale, buildNumber) ??
            (throw ReleaseException(
              'The Google Play notes of $locale for $buildNumber are missing.',
            )),
    };
  }
}
