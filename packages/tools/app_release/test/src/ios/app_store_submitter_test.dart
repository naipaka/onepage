import 'dart:io';

import 'package:app_release/src/ios/app_store_connect_client.dart';
import 'package:app_release/src/ios/app_store_submitter.dart';
import 'package:app_release/src/release_exception.dart';
import 'package:test/test.dart';

import '../../helpers/fake_app_store_connect.dart';

Json _resource(
  String type,
  String id,
  Json attributes, [
  Json? relationships,
]) => {
  'type': type,
  'id': id,
  'attributes': attributes,
  'relationships': ?relationships,
};

Json _version(String id, String versionString, String state) =>
    _resource('appStoreVersions', id, {
      'versionString': versionString,
      'appVersionState': state,
    });

Json _submission(
  String id,
  String state, {
  String? versionId,
  int itemCount = 0,
}) => _resource(
  'reviewSubmissions',
  id,
  {'state': state},
  {
    'appStoreVersionForReview': {
      'data': versionId == null
          ? null
          : {'type': 'appStoreVersions', 'id': versionId},
    },
    'items': {
      'data': [
        for (var index = 0; index < itemCount; index++)
          {'type': 'reviewSubmissionItems', 'id': 'item$index'},
      ],
    },
  },
);

void main() {
  late Directory directory;
  late AppStoreConnectCredentials credentials;
  late List<String> logs;
  late List<Duration> waits;

  setUpAll(() async {
    directory = Directory.systemTemp.createTempSync('submitter_test');
    credentials = await createCredentials(directory);
  });

  tearDownAll(() => directory.deleteSync(recursive: true));

  setUp(() {
    logs = [];
    waits = [];
  });

  AppStoreSubmitter submitterOf(FakeAppStoreConnect server) =>
      AppStoreSubmitter(
        client: AppStoreConnectClient(
          credentials: credentials,
          httpClient: server.httpClient,
        ),
        log: logs.add,
        wait: (duration) async => waits.add(duration),
      );

  group('findAppId', () {
    test('returns the app whose bundle ID matches exactly', () async {
      final server = FakeAppStoreConnect({
        'GET /v1/apps': (_) => {
          'data': [
            _resource('apps', '1', {'bundleId': 'com.example.app.dev'}),
            _resource('apps', '2', {'bundleId': 'com.example.app'}),
          ],
        },
      });

      expect(await submitterOf(server).findAppId('com.example.app'), '2');
      expect(server.requests.single.query, {
        'filter[bundleId]': 'com.example.app',
      });
    });

    test('throws when there is no such app', () async {
      final server = FakeAppStoreConnect({
        'GET /v1/apps': (_) => {'data': <Object>[]},
      });

      await expectLater(
        submitterOf(server).findAppId('com.example.app'),
        throwsA(isA<ReleaseException>()),
      );
    });
  });

  group('findBuildId', () {
    test('returns the build of the version and the build number', () async {
      final server = FakeAppStoreConnect({
        'GET /v1/builds': (_) => {
          'data': [
            _resource('builds', 'b1', {'processingState': 'PROCESSING'}),
          ],
        },
      });

      expect(
        await submitterOf(
          server,
        ).findBuildId(appId: '1', version: '1.12.0', buildNumber: '20'),
        'b1',
      );
      expect(server.requests.single.query, {
        'filter[app]': '1',
        'filter[preReleaseVersion.version]': '1.12.0',
        'filter[preReleaseVersion.platform]': 'IOS',
        'filter[version]': '20',
        'filter[processingState]': 'PROCESSING,FAILED,INVALID,VALID',
      });
    });

    test('returns null when the build is not uploaded', () async {
      final server = FakeAppStoreConnect({
        'GET /v1/builds': (_) => {'data': <Object>[]},
      });

      expect(
        await submitterOf(
          server,
        ).findBuildId(appId: '1', version: '1.12.0', buildNumber: '20'),
        isNull,
      );
    });
  });

  group('waitForValidBuild', () {
    test('waits until the build appears and is processed', () async {
      final states = [null, 'PROCESSING', 'VALID'];
      final server = FakeAppStoreConnect({
        'GET /v1/builds': (_) {
          final state = states.removeAt(0);
          return {
            'data': [
              if (state != null)
                _resource('builds', 'b1', {'processingState': state}),
            ],
          };
        },
      });

      expect(
        await submitterOf(
          server,
        ).waitForValidBuild(appId: '1', version: '1.12.0', buildNumber: '20'),
        'b1',
      );
      expect(waits, [
        AppStoreSubmitter.buildCheckInterval,
        AppStoreSubmitter.buildCheckInterval,
      ]);
    });

    test('throws when Apple cannot process the build', () async {
      final server = FakeAppStoreConnect({
        'GET /v1/builds': (_) => {
          'data': [
            _resource('builds', 'b1', {'processingState': 'INVALID'}),
          ],
        },
      });

      await expectLater(
        submitterOf(
          server,
        ).waitForValidBuild(appId: '1', version: '1.12.0', buildNumber: '20'),
        throwsA(
          isA<ReleaseException>().having(
            (e) => e.message,
            'message',
            contains('INVALID'),
          ),
        ),
      );
    });

    test('throws when the build stays processing', () async {
      final server = FakeAppStoreConnect({
        'GET /v1/builds': (_) => {
          'data': [
            _resource('builds', 'b1', {'processingState': 'PROCESSING'}),
          ],
        },
      });

      await expectLater(
        submitterOf(
          server,
        ).waitForValidBuild(appId: '1', version: '1.12.0', buildNumber: '20'),
        throwsA(isA<ReleaseException>()),
      );
      expect(waits, hasLength(AppStoreSubmitter.buildCheckCount));
    });
  });

  group('submit', () {
    /// An App Store Connect with an app `1` that has the localizations `ja`
    /// and `en-US`, and whose versions and submissions change with the
    /// requests.
    FakeAppStoreConnect serverWith({
      List<Json> versions = const [],
      List<Json> submissions = const [],
      String? attachedBuildId,
      String versionStateAfterItem = 'READY_FOR_REVIEW',
      String canceledState = 'COMPLETE',
    }) {
      final allVersions = [...versions];
      Json? versionNamed(String id) =>
          allVersions.where((version) => version['id'] == id).firstOrNull;
      return FakeAppStoreConnect({
        'GET /v1/apps/1/appStoreVersions': (request) {
          final versionString = request.query['filter[versionString]'];
          final states = request.query['filter[appVersionState]']?.split(',');
          bool matches(Json version) {
            final attributes = version['attributes']! as Json;
            final hasVersionString =
                versionString == null ||
                attributes['versionString'] == versionString;
            final hasState =
                states == null ||
                states.contains(attributes['appVersionState']);
            return hasVersionString && hasState;
          }

          return {'data': allVersions.where(matches).toList()};
        },
        'POST /v1/appStoreVersions': (request) {
          final version = _version(
            'new',
            ((request.body!['data']! as Json)['attributes']!
                    as Json)['versionString']!
                as String,
            'PREPARE_FOR_SUBMISSION',
          );
          allVersions.add(version);
          return {'data': version};
        },
        for (final id in ['v1', 'v2', 'new']) ...{
          'PATCH /v1/appStoreVersions/$id': (request) {
            final version = versionNamed(id)!;
            final attributes =
                (request.body!['data']! as Json)['attributes'] as Json?;
            (version['attributes']! as Json).addAll(attributes ?? {});
            return {'data': version};
          },
          'GET /v1/appStoreVersions/$id': (_) {
            final version = versionNamed(id)!;
            (version['attributes']! as Json)['appVersionState'] =
                versionStateAfterItem;
            return {'data': version};
          },
          'GET /v1/appStoreVersions/$id/build': (_) => {
            'data': attachedBuildId == null
                ? null
                : {'type': 'builds', 'id': attachedBuildId},
          },
          'GET /v1/appStoreVersions/$id/appStoreVersionLocalizations': (_) => {
            'data': [
              _resource('appStoreVersionLocalizations', 'l-ja', {
                'locale': 'ja',
              }),
              _resource('appStoreVersionLocalizations', 'l-en', {
                'locale': 'en-US',
              }),
            ],
          },
        },
        'PATCH /v1/appStoreVersionLocalizations/l-ja': (_) => null,
        'PATCH /v1/appStoreVersionLocalizations/l-en': (_) => null,
        'GET /v1/apps/1/reviewSubmissions': (_) => {'data': submissions},
        'POST /v1/reviewSubmissions': (_) => {
          'data': _submission('created', 'READY_FOR_REVIEW'),
        },
        'POST /v1/reviewSubmissionItems': (_) => {
          'data': {'type': 'reviewSubmissionItems', 'id': 'item'},
        },
        for (final id in ['created', 'draft', 'rejected']) ...{
          'PATCH /v1/reviewSubmissions/$id': (request) => {
            'data': _submission(id, 'WAITING_FOR_REVIEW'),
          },
          'GET /v1/reviewSubmissions/$id': (_) => {
            'data': _submission(id, canceledState),
          },
        },
      });
    }

    Future<void> submit(FakeAppStoreConnect server) =>
        submitterOf(server).submit(
          appId: '1',
          version: '1.12.0',
          buildId: 'b1',
          notesByLocale: {'ja': '検索', 'en-US': 'Search'},
        );

    test(
      'creates the version, sets its build and notes, and submits it',
      () async {
        final server = serverWith();

        await submit(server);

        expect(server.changes, [
          'POST /v1/appStoreVersions',
          'PATCH /v1/appStoreVersions/new',
          'PATCH /v1/appStoreVersionLocalizations/l-ja',
          'PATCH /v1/appStoreVersionLocalizations/l-en',
          'POST /v1/reviewSubmissions',
          'POST /v1/reviewSubmissionItems',
          'PATCH /v1/reviewSubmissions/created',
        ]);
        expect(server.bodyOf('POST /v1/appStoreVersions'), {
          'data': {
            'type': 'appStoreVersions',
            'attributes': {
              'platform': 'IOS',
              'versionString': '1.12.0',
              'releaseType': 'AFTER_APPROVAL',
            },
            'relationships': {
              'app': {
                'data': {'type': 'apps', 'id': '1'},
              },
            },
          },
        });
        expect(server.bodyOf('PATCH /v1/appStoreVersions/new'), {
          'data': {
            'type': 'appStoreVersions',
            'id': 'new',
            'attributes': {'releaseType': 'AFTER_APPROVAL'},
            'relationships': {
              'build': {
                'data': {'type': 'builds', 'id': 'b1'},
              },
            },
          },
        });
        expect(server.bodyOf('PATCH /v1/appStoreVersionLocalizations/l-ja'), {
          'data': {
            'type': 'appStoreVersionLocalizations',
            'id': 'l-ja',
            'attributes': {'whatsNew': '検索'},
          },
        });
        expect(server.bodyOf('POST /v1/reviewSubmissions'), {
          'data': {
            'type': 'reviewSubmissions',
            'attributes': {'platform': 'IOS'},
            'relationships': {
              'app': {
                'data': {'type': 'apps', 'id': '1'},
              },
            },
          },
        });
        expect(server.bodyOf('POST /v1/reviewSubmissionItems'), {
          'data': {
            'type': 'reviewSubmissionItems',
            'relationships': {
              'reviewSubmission': {
                'data': {'type': 'reviewSubmissions', 'id': 'created'},
              },
              'appStoreVersion': {
                'data': {'type': 'appStoreVersions', 'id': 'new'},
              },
            },
          },
        });
        expect(server.bodyOf('PATCH /v1/reviewSubmissions/created'), {
          'data': {
            'type': 'reviewSubmissions',
            'id': 'created',
            'attributes': {'submitted': true},
          },
        });
      },
    );

    test('uses the version when it exists and can change', () async {
      final server = serverWith(
        versions: [_version('v1', '1.12.0', 'DEVELOPER_REJECTED')],
      );

      await submit(server);

      expect(server.changes.first, 'PATCH /v1/appStoreVersions/v1');
    });

    test('renames another version that can still change', () async {
      final server = serverWith(
        versions: [
          _version('v2', '1.11.0', 'READY_FOR_DISTRIBUTION'),
          _version('v1', '1.11.1', 'PREPARE_FOR_SUBMISSION'),
        ],
      );

      await submit(server);

      expect(server.changes.take(2), [
        'PATCH /v1/appStoreVersions/v1',
        'PATCH /v1/appStoreVersions/v1',
      ]);
      expect(
        server.requests
            .firstWhere(
              (request) => request.path == '/v1/appStoreVersions/v1',
            )
            .body,
        {
          'data': {
            'type': 'appStoreVersions',
            'id': 'v1',
            'attributes': {'versionString': '1.12.0'},
          },
        },
      );
    });

    test('does nothing when the version is in review with the build', () async {
      final server = serverWith(
        versions: [_version('v1', '1.12.0', 'WAITING_FOR_REVIEW')],
        attachedBuildId: 'b1',
      );

      await submit(server);

      expect(server.changes, isEmpty);
      expect(logs, ['The version 1.12.0 has been submitted with this build.']);
    });

    test('throws when the version is in review with another build', () async {
      final server = serverWith(
        versions: [_version('v1', '1.12.0', 'IN_REVIEW')],
        attachedBuildId: 'b0',
      );

      await expectLater(
        submit(server),
        throwsA(
          isA<ReleaseException>().having(
            (e) => e.message,
            'message',
            contains('IN_REVIEW'),
          ),
        ),
      );
      expect(server.changes, isEmpty);
    });

    test('throws when the version has been released with no build', () async {
      final server = serverWith(
        versions: [_version('v1', '1.12.0', 'READY_FOR_DISTRIBUTION')],
      );

      await expectLater(submit(server), throwsA(isA<ReleaseException>()));
    });

    test(
      'cancels the rejected submission of the version and submits anew',
      () async {
        final server = serverWith(
          versions: [_version('v1', '1.12.0', 'REJECTED')],
          submissions: [
            _submission('rejected', 'UNRESOLVED_ISSUES', versionId: 'v1'),
          ],
        );

        await submit(server);

        expect(server.changes, [
          'PATCH /v1/reviewSubmissions/rejected',
          'PATCH /v1/appStoreVersions/v1',
          'PATCH /v1/appStoreVersionLocalizations/l-ja',
          'PATCH /v1/appStoreVersionLocalizations/l-en',
          'POST /v1/reviewSubmissions',
          'POST /v1/reviewSubmissionItems',
          'PATCH /v1/reviewSubmissions/created',
        ]);
        expect(server.bodyOf('PATCH /v1/reviewSubmissions/rejected'), {
          'data': {
            'type': 'reviewSubmissions',
            'id': 'rejected',
            'attributes': {'canceled': true},
          },
        });
      },
    );

    test('throws when the rejected submission is not canceled', () async {
      final server = serverWith(
        versions: [_version('v1', '1.12.0', 'REJECTED')],
        submissions: [
          _submission('rejected', 'UNRESOLVED_ISSUES', versionId: 'v1'),
        ],
        canceledState: 'CANCELING',
      );

      await expectLater(submit(server), throwsA(isA<ReleaseException>()));
      expect(waits, hasLength(20));
    });

    test('throws when another submission is open', () async {
      final server = serverWith(
        submissions: [
          _submission('other', 'UNRESOLVED_ISSUES', versionId: 'v0'),
        ],
      );

      await expectLater(
        submit(server),
        throwsA(
          isA<ReleaseException>().having(
            (e) => e.message,
            'message',
            contains('UNRESOLVED_ISSUES'),
          ),
        ),
      );
    });

    test('adds the version to an empty draft submission', () async {
      final server = serverWith(
        submissions: [_submission('draft', 'READY_FOR_REVIEW')],
      );

      await submit(server);

      expect(server.changes.skip(4), [
        'POST /v1/reviewSubmissionItems',
        'PATCH /v1/reviewSubmissions/draft',
      ]);
    });

    test('submits a draft that has the version', () async {
      final server = serverWith(
        versions: [_version('v1', '1.12.0', 'READY_FOR_REVIEW')],
        submissions: [
          _submission(
            'draft',
            'READY_FOR_REVIEW',
            versionId: 'v1',
            itemCount: 1,
          ),
        ],
      );

      await submit(server);

      expect(server.changes.last, 'PATCH /v1/reviewSubmissions/draft');
      expect(server.changes, isNot(contains('POST /v1/reviewSubmissionItems')));
    });

    test('throws for a draft that has other items', () async {
      final server = serverWith(
        submissions: [_submission('draft', 'READY_FOR_REVIEW', itemCount: 1)],
      );

      await expectLater(submit(server), throwsA(isA<ReleaseException>()));
      expect(
        server.changes,
        isNot(contains('PATCH /v1/reviewSubmissions/draft')),
      );
    });

    test('submits after waiting for the version to be ready', () async {
      final server = serverWith(
        versionStateAfterItem: 'PREPARE_FOR_SUBMISSION',
      );

      await submit(server);

      expect(waits, hasLength(10));
      expect(server.changes.last, 'PATCH /v1/reviewSubmissions/created');
    });

    test('throws for a locale that the version does not have', () async {
      final server = serverWith();

      await expectLater(
        submitterOf(server).submit(
          appId: '1',
          version: '1.12.0',
          buildId: 'b1',
          notesByLocale: {'fr-FR': 'Recherche'},
        ),
        throwsA(
          isA<ReleaseException>().having(
            (e) => e.message,
            'message',
            contains('fr-FR'),
          ),
        ),
      );
    });
  });
}
