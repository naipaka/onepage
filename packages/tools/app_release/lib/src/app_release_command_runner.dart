import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:googleapis/androidpublisher/v3.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';

import 'android/android_release.dart';
import 'android/google_play_publisher.dart';
import 'app_version.dart';
import 'ios/app_store_connect_client.dart';
import 'ios/app_store_submitter.dart';
import 'ios/ios_release.dart';
import 'process_runner.dart';
import 'release_exception.dart';
import 'release_notes.dart';
import 'release_preparer.dart';

/// {@template app_release.AppReleaseCommandRunner}
/// The `app_release` command, which prepares a release of the app and
/// submits it to the App Store and Google Play.
/// {@endtemplate}
final class AppReleaseCommandRunner extends CommandRunner<void> {
  /// {@macro app_release.AppReleaseCommandRunner}
  new()
    : super(
        'app_release',
        'Prepares a release of the app and submits it to the stores.',
      ) {
    argParser.addOption(
      'app-directory',
      help: 'The folder of the Flutter app.',
      defaultsTo: p.join('packages', 'app'),
    );
    addCommand(_PrepareCommand());
    addCommand(_IosCommand());
    addCommand(_AndroidCommand());
  }

  /// Runs [args], and prints the error and exits with 1 when a step fails.
  Future<void> runOrExit(List<String> args) async {
    try {
      await run(args);
    } on UsageException catch (error) {
      stderr.writeln(error);
      exitCode = 64;
    } on ReleaseException catch (error) {
      stderr.writeln(error);
      exitCode = 1;
    }
  }
}

abstract class _AppCommand extends Command<void> {
  Directory get appDirectory =>
      Directory(globalResults!.option('app-directory')!);

  /// The `flutter` of the SDK that runs this tool, so that `fvm dart run`
  /// builds with the Flutter version of the project.
  String get flutter {
    final sdkBin = p.dirname(
      p.dirname(p.dirname(p.dirname(Platform.resolvedExecutable))),
    );
    final flutter = p.join(sdkBin, 'flutter');
    return File(flutter).existsSync() ? flutter : 'flutter';
  }

  void addDartDefineOption() => argParser.addOption(
    'dart-define-from-file',
    help: 'The dart-define file of the release build, relative to the app.',
    defaultsTo: p.join('dart_defines', 'prod.env'),
  );

  void log(String message) => stdout.writeln(message);
}

final class _PrepareCommand extends _AppCommand {
  new() {
    argParser
      ..addOption(
        'version',
        help:
            'The new version, such as 1.2.0. Without it, only the build '
            'number goes up.',
      )
      ..addOption(
        'notes-ja',
        help: r'The Japanese release notes. "\n" makes a line break.',
      )
      ..addOption(
        'notes-en',
        help: r'The English release notes. "\n" makes a line break.',
      );
  }

  @override
  String get name => 'prepare';

  @override
  String get description =>
      'Raises the build number, and the version when given, and writes the '
      'release notes. Without notes, the version keeps its notes, and a new '
      'version gets the default notes.';

  @override
  Future<void> run() async {
    final results = argResults!;
    final version = results.option('version');
    final notesByLanguage = {
      for (final language in ['ja', 'en'])
        if (results.option('notes-$language') case final notes?
            when notes.isNotEmpty)
          language: notes.replaceAll(r'\n', '\n'),
    };
    final next =
        ReleasePreparer(
          pubspec: PubspecFile(File(p.join(appDirectory.path, 'pubspec.yaml'))),
          releaseNotes: ReleaseNotes(
            Directory(p.join(appDirectory.path, 'metadata')),
          ),
        ).prepare(
          version: version == null || version.isEmpty
              ? null
              : _parseVersion(version),
          notesByLanguage: notesByLanguage,
        );
    log('Prepared $next.');
  }

  static Version _parseVersion(String text) {
    if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(text)) {
      throw ReleaseException(
        'The version must be in the form 1.0.0, but it is: $text',
      );
    }
    return Version.parse(text);
  }
}

final class _IosCommand extends _AppCommand {
  new() {
    addDartDefineOption();
  }

  @override
  String get name => 'ios';

  @override
  String get description =>
      'Builds the iOS app, uploads it to App Store Connect, and submits it '
      'for review. Needs APP_STORE_CONNECT_API_KEY_PATH, '
      'APP_STORE_CONNECT_API_KEY_ID, and APP_STORE_CONNECT_API_ISSUER_ID.';

  @override
  Future<void> run() async {
    final credentials = AppStoreConnectCredentials.fromEnvironment(
      Platform.environment,
    );
    final httpClient = http.Client();
    try {
      await IosRelease(
        appDirectory: appDirectory,
        dartDefineFile: argResults!.option('dart-define-from-file')!,
        credentials: credentials,
        submitter: AppStoreSubmitter(
          client: AppStoreConnectClient(
            credentials: credentials,
            httpClient: httpClient,
          ),
          log: log,
          wait: Future<void>.delayed,
        ),
        processRunner: const ProcessRunner(),
        flutter: flutter,
        log: log,
      ).run();
    } finally {
      httpClient.close();
    }
  }
}

final class _AndroidCommand extends _AppCommand {
  new() {
    addDartDefineOption();
  }

  static const _keyVariable = 'GOOGLE_PLAY_SERVICE_ACCOUNT_KEY_PATH';

  @override
  String get name => 'android';

  @override
  String get description =>
      'Builds the Android app bundle and releases it on the production track '
      'of Google Play, which sends it for review. Needs $_keyVariable, the '
      'JSON key of a service account.';

  @override
  Future<void> run() async {
    final keyPath = Platform.environment[_keyVariable];
    if (keyPath == null || keyPath.isEmpty) {
      throw const ReleaseException(
        'Set the environment variable $_keyVariable.',
      );
    }
    final client = await clientViaServiceAccount(
      ServiceAccountCredentials.fromJson(File(keyPath).readAsStringSync()),
      [AndroidPublisherApi.androidpublisherScope],
    );
    try {
      await AndroidRelease(
        appDirectory: appDirectory,
        dartDefineFile: argResults!.option('dart-define-from-file')!,
        publisher: GooglePlayPublisher(
          api: AndroidPublisherApi(client),
          log: log,
        ),
        processRunner: const ProcessRunner(),
        flutter: flutter,
        log: log,
      ).run();
    } finally {
      client.close();
    }
  }
}
