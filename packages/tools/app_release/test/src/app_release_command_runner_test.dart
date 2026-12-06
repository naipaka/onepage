import 'dart:convert';
import 'dart:io';

import 'package:app_release/app_release.dart';
import 'package:app_release/src/release_exception.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/fake_process_runner.dart';

void main() {
  late Directory appDirectory;

  String appPath(String path) => p.join(appDirectory.path, path);

  void writeFile(String path, String text) => File(appPath(path))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  String? readFile(String path) {
    final file = File(appPath(path));
    return file.existsSync() ? file.readAsStringSync() : null;
  }

  setUp(() {
    appDirectory = Directory.systemTemp.createTempSync('command_runner_test');
    writeFile('pubspec.yaml', 'version: 1.11.0+19\n');
    writeFile('metadata/ja/release_notes.txt', '改善\n');
    writeFile('metadata/en-US/release_notes.txt', 'Fixes\n');
    writeFile('metadata/android/ja-JP/changelogs/19.txt', '改善\n');
    writeFile('metadata/android/en-US/changelogs/19.txt', 'Fixes\n');
    exitCode = 0;
  });

  tearDown(() {
    appDirectory.deleteSync(recursive: true);
    exitCode = 0;
  });

  Future<void> run(List<String> args) =>
      AppReleaseCommandRunner(ReleaseContext.system()).runOrExit([
        '--app-directory',
        appDirectory.path,
        ...args,
      ]);

  group('prepare', () {
    test('raises the version and writes the notes with line breaks', () async {
      await run([
        'prepare',
        '--version',
        '1.12.0',
        '--notes-ja',
        r'・検索\n・写真',
        '--notes-en',
        'Search',
      ]);

      expect(exitCode, 0);
      expect(readFile('pubspec.yaml'), 'version: 1.12.0+20\n');
      expect(readFile('metadata/ja/release_notes.txt'), '・検索\n・写真\n');
      expect(readFile('metadata/en-US/release_notes.txt'), 'Search\n');
    });

    test('exits with 1 for a new version with empty notes', () async {
      await run([
        'prepare',
        '--version',
        '1.12.0',
        '--notes-ja',
        '検索',
        '--notes-en',
        '',
      ]);

      expect(exitCode, 1);
      expect(readFile('pubspec.yaml'), 'version: 1.11.0+19\n');
    });

    test('raises only the build number without a version', () async {
      await run(['prepare', '--version', '']);

      expect(exitCode, 0);
      expect(readFile('pubspec.yaml'), 'version: 1.11.0+20\n');
    });

    test('exits with 1 for a version in another form', () async {
      await run(['prepare', '--version', 'v1.12']);

      expect(exitCode, 1);
      expect(readFile('pubspec.yaml'), 'version: 1.11.0+19\n');
    });
  });

  test('exits with 64 for an unknown option', () async {
    await run(['prepare', '--unknown']);

    expect(exitCode, 64);
  });

  test('prints the help of the commands', () async {
    for (final command in ['prepare', 'ios', 'android']) {
      await run(['help', command]);
    }

    expect(exitCode, 0);
  });

  group('with a fake context', () {
    late FakeProcessRunner runner;
    late List<String> logs;
    late Map<String, String> environment;
    late bool isHttpClientClosed;
    late String? googlePlayKey;

    setUp(() {
      // The fake runner stops each release at its first command.
      runner = FakeProcessRunner(
        (_) => throw const ReleaseException('Stopped by the test.'),
      );
      logs = [];
      environment = {
        'APP_STORE_CONNECT_API_KEY_ID': 'id',
        'APP_STORE_CONNECT_API_ISSUER_ID': 'issuer',
        'APP_STORE_CONNECT_API_KEY_PATH': 'key.p8',
        'GOOGLE_PLAY_SERVICE_ACCOUNT_KEY_PATH': appPath('service.json'),
      };
      writeFile('service.json', '{"type": "service_account"}');
      writeFile('metadata/ja/release_notes.txt', '検索');
      writeFile('metadata/en-US/release_notes.txt', 'Search');
      isHttpClientClosed = false;
      googlePlayKey = null;
    });

    ReleaseContext context({String dartExecutable = '/none/bin/dart'}) =>
        ReleaseContext(
          processRunner: runner,
          environment: environment,
          dartExecutable: dartExecutable,
          createHttpClient: () => _ClosableClient(
            onClose: () => isHttpClientClosed = true,
          ),
          createGooglePlayClient: (key) async {
            googlePlayKey = key;
            return _ClosableClient(onClose: () => isHttpClientClosed = true);
          },
          wait: (_) async {},
          log: logs.add,
        );

    Future<void> runWith(ReleaseContext context, List<String> args) =>
        AppReleaseCommandRunner(context).runOrExit([
          '--app-directory',
          appDirectory.path,
          ...args,
        ]);

    test('ios builds with the given dart-define file', () async {
      await runWith(context(), [
        'ios',
        '--dart-define-from-file',
        'dart_defines/dev.env',
      ]);

      expect(exitCode, 1);
      expect(runner.commands.single.executable, 'flutter');
      expect(
        runner.commands.single.arguments,
        contains('--dart-define-from-file=dart_defines/dev.env'),
      );
      expect(isHttpClientClosed, isTrue);
    });

    test('ios exits with 1 without the API key', () async {
      environment.remove('APP_STORE_CONNECT_API_KEY_ID');

      await runWith(context(), ['ios']);

      expect(exitCode, 1);
      expect(runner.commands, isEmpty);
    });

    test('android builds with the service account of the key', () async {
      await runWith(context(), ['android']);

      expect(exitCode, 1);
      expect(googlePlayKey, '{"type": "service_account"}');
      expect(runner.commands.single.arguments, [
        'build',
        'appbundle',
        '--release',
        '--dart-define-from-file=dart_defines/prod.env',
      ]);
      expect(isHttpClientClosed, isTrue);
    });

    test('android exits with 1 without the service account key', () async {
      environment.remove('GOOGLE_PLAY_SERVICE_ACCOUNT_KEY_PATH');

      await runWith(context(), ['android']);

      expect(exitCode, 1);
      expect(googlePlayKey, isNull);
    });

    test('prepare logs the new version', () async {
      await runWith(context(), ['prepare']);

      expect(logs, ['Prepared 1.11.0+20.']);
    });

    test('runs the flutter of the SDK that runs the tool', () {
      final sdk = Directory(appPath('flutter'));
      File(p.join(sdk.path, 'bin', 'flutter')).createSync(recursive: true);

      expect(
        context(
          dartExecutable: p.join(sdk.path, 'bin/cache/dart-sdk/bin/dart'),
        ).flutter,
        p.join(sdk.path, 'bin', 'flutter'),
      );
      expect(context().flutter, 'flutter');
    });
  });

  test('authorizes the Google Play client as the service account', () async {
    final key = await Process.run('openssl', [
      'genpkey',
      '-algorithm',
      'RSA',
      '-pkeyopt',
      'rsa_keygen_bits:2048',
    ]);
    final scopes = <String>[];
    final client = await ReleaseContext.googlePlayClientOf(
      jsonEncode({
        'type': 'service_account',
        'client_id': 'client',
        'client_email': 'release@example.iam.gserviceaccount.com',
        'private_key': key.stdout,
      }),
      baseClient: MockClient((request) async {
        final assertion = request.bodyFields['assertion']!.split('.')[1];
        final claims = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(assertion))),
        ) as Map<String, Object?>;
        scopes.add(claims['scope']! as String);
        return http.Response(
          jsonEncode({
            'access_token': 'token',
            'token_type': 'Bearer',
            'expires_in': 3600,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    client.close();

    expect(scopes, ['https://www.googleapis.com/auth/androidpublisher']);
  });
}

/// An HTTP client that tells when it is closed.
class _ClosableClient extends http.BaseClient {
  new({required this.onClose});

  final void Function() onClose;

  final _client = MockClient((_) async => http.Response('', 404));

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _client.send(request);

  @override
  void close() => onClose();
}
