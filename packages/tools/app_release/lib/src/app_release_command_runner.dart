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

/// {@template app_release.ReleaseContext}
/// What the commands of [AppReleaseCommandRunner] use from outside the tool.
/// {@endtemplate}
final class ReleaseContext {
  /// {@macro app_release.ReleaseContext}
  const new({
    required this.processRunner,
    required this.environment,
    required this.dartExecutable,
    required this.createHttpClient,
    required this.createGooglePlayClient,
    required this.wait,
    required this.log,
  });

  /// {@macro app_release.ReleaseContext}
  ///
  /// Uses the processes, the environment, and the network of this machine.
  factory system() => ReleaseContext(
    processRunner: const ProcessRunner(),
    environment: Platform.environment,
    dartExecutable: Platform.resolvedExecutable,
    createHttpClient: http.Client.new,
    createGooglePlayClient: googlePlayClientOf,
    wait: Future<void>.delayed,
    log: stdout.writeln,
  );

  /// Runs the external commands.
  final ProcessRunner processRunner;

  /// The environment variables.
  final Map<String, String> environment;

  /// The path of the `dart` that runs this tool.
  final String dartExecutable;

  /// Creates the HTTP client of App Store Connect.
  final http.Client Function() createHttpClient;

  /// Creates the HTTP client of Google Play from the JSON key of a service
  /// account.
  final Future<http.Client> Function(String serviceAccountKey)
  createGooglePlayClient;

  /// Waits for the given time.
  final Future<void> Function(Duration duration) wait;

  /// Prints a line of progress.
  final void Function(String message) log;

  /// The `flutter` of the SDK of [dartExecutable], so that `fvm dart run`
  /// builds with the Flutter version of the project.
  String get flutter {
    // dartExecutable is <Flutter SDK>/bin/cache/dart-sdk/bin/dart.
    final flutterBin = p.dirname(
      p.dirname(p.dirname(p.dirname(dartExecutable))),
    );
    final flutter = p.join(flutterBin, 'flutter');
    return File(flutter).existsSync() ? flutter : 'flutter';
  }

  /// An HTTP client authorized as the service account of
  /// [serviceAccountKey] to use the Google Play Developer API, which sends
  /// its requests with [baseClient] when given.
  static Future<http.Client> googlePlayClientOf(
    String serviceAccountKey, {
    http.Client? baseClient,
  }) => clientViaServiceAccount(
    ServiceAccountCredentials.fromJson(serviceAccountKey),
    [AndroidPublisherApi.androidpublisherScope],
    baseClient: baseClient,
  );
}

/// {@template app_release.AppReleaseCommandRunner}
/// The `app_release` command, which prepares a release of the app and
/// submits it to the App Store and Google Play.
/// {@endtemplate}
final class AppReleaseCommandRunner extends CommandRunner<void> {
  /// {@macro app_release.AppReleaseCommandRunner}
  new(ReleaseContext context)
    : super(
        'app_release',
        'Prepares a release of the app and submits it to the stores.',
      ) {
    argParser.addOption(
      'app-directory',
      help: 'The folder of the Flutter app.',
      defaultsTo: p.join('packages', 'app'),
    );
    addCommand(_PrepareCommand(context));
    addCommand(_IosCommand(context));
    addCommand(_AndroidCommand(context));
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
  new(this.context);

  final ReleaseContext context;

  Directory get appDirectory =>
      Directory(globalResults!.option('app-directory')!);

  String get dartDefineFile => argResults!.option('dart-define-from-file')!;

  void addDartDefineOption() => argParser.addOption(
    'dart-define-from-file',
    help: 'The dart-define file of the release build, relative to the app.',
    defaultsTo: p.join('dart_defines', 'prod.env'),
  );
}

final class _PrepareCommand extends _AppCommand {
  new(super.context) {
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
      'release notes. A new version needs the notes of every language; '
      'without notes, the same version keeps its notes.';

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
    context.log('Prepared $next.');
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
  new(super.context) {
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
      context.environment,
    );
    final httpClient = context.createHttpClient();
    try {
      await IosRelease(
        appDirectory: appDirectory,
        dartDefineFile: dartDefineFile,
        credentials: credentials,
        submitter: AppStoreSubmitter(
          client: AppStoreConnectClient(
            credentials: credentials,
            httpClient: httpClient,
          ),
          log: context.log,
          wait: context.wait,
        ),
        processRunner: context.processRunner,
        flutter: context.flutter,
        log: context.log,
      ).run();
    } finally {
      httpClient.close();
    }
  }
}

final class _AndroidCommand extends _AppCommand {
  new(super.context) {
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
    final keyPath = context.environment[_keyVariable];
    if (keyPath == null || keyPath.isEmpty) {
      throw const ReleaseException(
        'Set the environment variable $_keyVariable.',
      );
    }
    final client = await context.createGooglePlayClient(
      File(keyPath).readAsStringSync(),
    );
    try {
      await AndroidRelease(
        appDirectory: appDirectory,
        dartDefineFile: dartDefineFile,
        publisher: GooglePlayPublisher(
          api: AndroidPublisherApi(client),
          log: context.log,
        ),
        processRunner: context.processRunner,
        flutter: context.flutter,
        log: context.log,
      ).run();
    } finally {
      client.close();
    }
  }
}
