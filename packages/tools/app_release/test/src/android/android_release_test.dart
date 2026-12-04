import 'dart:io';

import 'package:app_release/src/android/android_release.dart';
import 'package:app_release/src/android/google_play_publisher.dart';
import 'package:app_release/src/release_exception.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../helpers/fake_google_play.dart';
import '../../helpers/fake_process_runner.dart';
import '../../helpers/manifest_bytes.dart';

void main() {
  late Directory appDirectory;
  late List<String> logs;

  String appPath(String path) => p.join(appDirectory.path, path);

  void writeFile(String path, String text) => File(appPath(path))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  setUp(() {
    appDirectory = Directory.systemTemp.createTempSync(
      'android_trackReleasetest',
    );
    logs = [];
    writeFile('pubspec.yaml', 'version: 1.12.0+20\n');
    writeFile('metadata/android/ja-JP/changelogs/20.txt', '検索\n');
    writeFile('metadata/android/en-US/changelogs/20.txt', 'Fixes\n');
  });

  tearDown(() => appDirectory.deleteSync(recursive: true));

  Object? handle(RunCommand command) {
    switch (command.executable) {
      case 'flutter':
        writeFile('build/app/outputs/bundle/release/app-release.aab', 'aab');
        return null;
      case 'unzip':
        return manifestOf('com.example.app');
    }
    return null;
  }

  AndroidRelease release(FakeProcessRunner runner, FakeGooglePlay play) =>
      AndroidRelease(
        appDirectory: appDirectory,
        dartDefineFile: 'dart_defines/prod.env',
        publisher: GooglePlayPublisher(api: play.api, log: logs.add),
        processRunner: runner,
        flutter: 'flutter',
        log: logs.add,
      );

  test('builds the bundle and releases it with the notes', () async {
    final runner = FakeProcessRunner(handle);
    final play = FakeGooglePlay();

    await release(runner, play).run();

    final bundle = appPath('build/app/outputs/bundle/release/app-release.aab');
    expect(
      [
        for (final command in runner.commands)
          [command.workingDirectory, command.executable, ...command.arguments],
      ],
      [
        [
          appDirectory.path,
          'flutter',
          'build',
          'appbundle',
          '--release',
          '--dart-define-from-file=dart_defines/prod.env',
        ],
        [null, 'unzip', '-p', bundle, 'base/manifest/AndroidManifest.xml'],
      ],
    );
    expect(play.uploaded, 'aab'.codeUnits);
    final trackRelease =
        (play.updatedTrack!['releases']! as List).single as Map;
    expect(trackRelease['versionCodes'], ['20']);
    expect(trackRelease, isNot(contains('name')));
    expect(trackRelease['releaseNotes'], [
      {'language': 'en-US', 'text': 'Fixes'},
      {'language': 'ja-JP', 'text': '検索'},
    ]);
    expect(logs.last, 'Sent 1.12.0+20 to Google Play for review.');
  });

  test('throws when a locale has no notes for the build', () async {
    File(appPath('metadata/android/en-US/changelogs/20.txt')).deleteSync();
    final runner = FakeProcessRunner(handle);

    await expectLater(
      release(runner, FakeGooglePlay()).run(),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          contains('en-US'),
        ),
      ),
    );
    expect(runner.commands, isEmpty);
  });

  test('throws when there is no Google Play locale', () async {
    Directory(appPath('metadata')).deleteSync(recursive: true);
    final runner = FakeProcessRunner(handle);

    await expectLater(
      release(runner, FakeGooglePlay()).run(),
      throwsA(isA<ReleaseException>()),
    );
    expect(runner.commands, isEmpty);
  });
}
