import 'dart:io';

import 'package:app_release/src/android/google_play_publisher.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../helpers/fake_google_play.dart';

void main() {
  late Directory directory;
  late File bundle;
  late List<String> logs;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('publisher_test');
    bundle = File(p.join(directory.path, 'app-release.aab'))
      ..writeAsBytesSync([1, 2, 3]);
    logs = [];
  });

  tearDown(() => directory.deleteSync(recursive: true));

  Future<void> publish(FakeGooglePlay play) =>
      GooglePlayPublisher(api: play.api, log: logs.add).publish(
        packageName: 'com.example.app',
        bundle: bundle,
        versionCode: 20,
        versionName: '1.12.0',
        notesByLocale: {'ja-JP': '検索', 'en-US': 'Search'},
      );

  test('uploads the bundle and releases it on the production track', () async {
    final play = FakeGooglePlay(releasedCodes: ['19'], uploadedCodes: [19]);

    await publish(play);

    expect(play.requests, [
      'POST /edits',
      'GET /edits/e1/tracks/production',
      'GET /edits/e1/bundles',
      'POST /edits/e1/bundles',
      'PUT /session',
      'PUT /edits/e1/tracks/production',
      'POST /edits/e1:commit',
    ]);
    expect(play.uploaded, [1, 2, 3]);
    expect(play.updatedTrack, {
      'releases': [
        {
          'name': '1.12.0',
          'releaseNotes': [
            {'language': 'ja-JP', 'text': '検索'},
            {'language': 'en-US', 'text': 'Search'},
          ],
          'status': 'completed',
          'versionCodes': ['20'],
        },
      ],
      'track': 'production',
    });
  });

  test('releases a bundle that Google Play has without uploading', () async {
    final play = FakeGooglePlay(uploadedCodes: [20]);

    await publish(play);

    expect(play.requests, isNot(contains('PUT /session')));
    expect(play.requests.last, 'POST /edits/e1:commit');
    expect(logs, contains('Google Play has 1.12.0 (20).'));
  });

  test('does nothing when the production track has the build', () async {
    final play = FakeGooglePlay(releasedCodes: ['20']);

    await publish(play);

    expect(play.requests, [
      'POST /edits',
      'GET /edits/e1/tracks/production',
      'DELETE /edits/e1',
    ]);
    expect(logs, ['The production track has 1.12.0 (20).']);
  });
}
