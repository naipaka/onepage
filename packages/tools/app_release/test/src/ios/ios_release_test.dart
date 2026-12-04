import 'dart:convert';
import 'dart:io';

import 'package:app_release/src/ios/app_store_connect_client.dart';
import 'package:app_release/src/ios/app_store_submitter.dart';
import 'package:app_release/src/ios/ios_release.dart';
import 'package:app_release/src/release_exception.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../helpers/fake_app_store_connect.dart';
import '../../helpers/fake_process_runner.dart';

void main() {
  late Directory directory;
  late Directory appDirectory;
  late AppStoreConnectCredentials credentials;
  late List<String> logs;

  late Map<String, Object?> info;
  late List<Json> targets;
  late Map<String, Map<String, Object?>> signedEntitlements;
  late int exportedIpaCount;
  late String? uploadedKey;

  String appPath(String path) => p.join(appDirectory.path, path);

  String archivedApp() => appPath(
    'build/ios/archive/Runner.xcarchive/Products/Applications/Runner.app',
  );

  void createDirectories(String root, List<String> paths) {
    for (final path in paths) {
      Directory(p.join(root, path)).createSync(recursive: true);
    }
  }

  Object? handle(RunCommand command) {
    final [first, ...rest] = command.arguments;
    switch (command.executable) {
      case 'flutter':
        createDirectories(archivedApp(), [
          'Frameworks/Flutter.framework',
          'Frameworks/Resources.bundle',
          'PlugIns/Widget.appex/Frameworks/Shared.framework',
        ]);
        File(p.join(archivedApp(), 'Info.plist')).createSync();
        File(p.join(archivedApp(), 'Frameworks/libswift.dylib')).createSync();
        return null;
      case 'plutil':
        final path = command.arguments.last;
        if (path.endsWith('Info.plist')) {
          return jsonEncode(info);
        }
        // The entitlements files are JSON in these tests.
        return File(path).readAsStringSync();
      case 'xcodebuild' when first == '-showBuildSettings':
        return jsonEncode(targets);
      case 'xcodebuild' when first == '-exportArchive':
        final exportPath = rest[rest.indexOf('-exportPath') + 1];
        for (var index = 0; index < exportedIpaCount; index++) {
          File(p.join(exportPath, 'Runner$index.ipa'))
            ..createSync(recursive: true)
            ..writeAsStringSync('ipa');
        }
        return null;
      case 'ditto':
        createDirectories(command.arguments.last, [
          'Payload/Runner.app/PlugIns/Widget.appex',
        ]);
        return null;
      case 'codesign' when first == '--display':
        return jsonEncode(signedEntitlements[p.basename(rest.last)]);
      case 'xcrun':
        uploadedKey = File(
          p.join(
            command.workingDirectory!,
            'private_keys',
            'AuthKey_TESTKEY.p8',
          ),
        ).readAsStringSync();
        return null;
    }
    return null;
  }

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('ios_release_test');
    appDirectory = Directory(p.join(directory.path, 'app'))..createSync();
    credentials = await createCredentials(directory);
    logs = [];
    File(appPath('pubspec.yaml')).writeAsStringSync('version: 1.12.0+20\n');
    for (final (locale, notes) in [('ja', '検索'), ('en-US', 'Search')]) {
      File(appPath('metadata/$locale/release_notes.txt'))
        ..createSync(recursive: true)
        ..writeAsStringSync('$notes\n');
    }
    // The entitlements files are JSON, which the fake plutil returns as is.
    File(appPath('ios/Runner/Runner.entitlements'))
      ..createSync(recursive: true)
      ..writeAsStringSync('{"aps-environment": "development"}');
    File(appPath('ios/Widget/Widget.entitlements'))
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '{"keychain-access-groups": '
        r'["$(AppIdentifierPrefix)${PRODUCT_BUNDLE_IDENTIFIER}"]}',
      );
    info = {
      'CFBundleIdentifier': 'com.example.app',
      'CFBundleShortVersionString': '1.12.0',
      'CFBundleVersion': '20',
    };
    targets = [
      {
        'target': 'Runner',
        'buildSettings': {
          'FULL_PRODUCT_NAME': 'Runner.app',
          'DEVELOPMENT_TEAM': 'TEAM123',
          'PROJECT_DIR': appPath('ios'),
          'CODE_SIGN_ENTITLEMENTS': 'Runner/Runner.entitlements',
        },
      },
      {
        'target': 'Widget',
        'buildSettings': {
          'FULL_PRODUCT_NAME': 'Widget.appex',
          'DEVELOPMENT_TEAM': 'TEAM123',
          'PROJECT_DIR': appPath('ios'),
          'PRODUCT_BUNDLE_IDENTIFIER': 'com.example.app.widget',
          'CODE_SIGN_ENTITLEMENTS': 'Widget/Widget.entitlements',
        },
      },
      {
        'target': 'Shared',
        'buildSettings': {
          'FULL_PRODUCT_NAME': 'Shared.framework',
          'CODE_SIGN_ENTITLEMENTS': '',
        },
      },
      {
        'target': 'Aggregate',
        'buildSettings': <String, String>{},
      },
    ];
    signedEntitlements = {
      'Runner.app': {
        'aps-environment': 'production',
        'application-identifier': 'TEAM123.com.example.app',
      },
      'Widget.appex': {
        'keychain-access-groups': ['TEAM123.com.example.app.widget'],
      },
    };
    exportedIpaCount = 1;
    uploadedKey = null;
  });

  tearDown(() => directory.deleteSync(recursive: true));

  /// An App Store Connect with the app `1`, whose build `b1` appears after
  /// the upload when [isUploaded] is false, and whose version 1.12.0 is in
  /// review with `b1`, so that the submission stops there.
  FakeAppStoreConnect server({bool isUploaded = false}) {
    var builds = isUploaded ? 1 : 0;
    return FakeAppStoreConnect({
      'GET /v1/apps': (_) => {
        'data': [
          {
            'type': 'apps',
            'id': '1',
            'attributes': {'bundleId': 'com.example.app'},
          },
        ],
      },
      'GET /v1/builds': (_) => {
        'data': [
          if (builds++ > 0)
            {
              'type': 'builds',
              'id': 'b1',
              'attributes': {'processingState': 'VALID'},
            },
        ],
      },
      'GET /v1/apps/1/appStoreVersions': (_) => {
        'data': [
          {
            'type': 'appStoreVersions',
            'id': 'v1',
            'attributes': {
              'versionString': '1.12.0',
              'appVersionState': 'WAITING_FOR_REVIEW',
            },
          },
        ],
      },
      'GET /v1/appStoreVersions/v1/build': (_) => {
        'data': {'type': 'builds', 'id': 'b1'},
      },
    });
  }

  IosRelease release(FakeProcessRunner runner, FakeAppStoreConnect server) =>
      IosRelease(
        appDirectory: appDirectory,
        dartDefineFile: 'dart_defines/prod.env',
        credentials: credentials,
        submitter: AppStoreSubmitter(
          client: AppStoreConnectClient(
            credentials: credentials,
            httpClient: server.httpClient,
          ),
          log: logs.add,
          wait: (_) async {},
        ),
        processRunner: runner,
        flutter: 'flutter',
        log: logs.add,
      );

  test('builds, signs, exports, uploads, and submits the app', () async {
    final runner = FakeProcessRunner(handle);

    await release(runner, server()).run();

    final app = archivedApp();
    final entitlements = appPath('build/ios/entitlements');
    final ipa = appPath('build/ios/ipa');
    final payloadApp = '$ipa/unzipped/Payload/Runner.app';
    final plutil = ['plutil', '-convert', 'json', '-o', '-'];
    final adHoc = ['codesign', '--force', '--sign', '-'];
    final display = ['codesign', '--display', '--entitlements', '-', '--xml'];
    expect(
      [
        for (final command in runner.commands)
          [command.executable, ...command.arguments],
      ],
      [
        [
          'flutter',
          'build',
          'ipa',
          '--release',
          '--no-codesign',
          '--dart-define-from-file=dart_defines/prod.env',
        ],
        [...plutil, '$app/Info.plist'],
        [
          'xcodebuild',
          '-showBuildSettings',
          '-json',
          '-workspace',
          'ios/Runner.xcworkspace',
          '-scheme',
          'Runner',
          '-configuration',
          'Release',
          '-sdk',
          'iphoneos',
        ],
        [...adHoc, '$app/Frameworks/Flutter.framework'],
        [...adHoc, '$app/Frameworks/libswift.dylib'],
        [...adHoc, '$app/PlugIns/Widget.appex/Frameworks/Shared.framework'],
        [...plutil, '$entitlements/Widget.appex.plist'],
        [
          ...adHoc,
          '--entitlements',
          '$entitlements/Widget.appex.plist',
          '$app/PlugIns/Widget.appex',
        ],
        [...plutil, '$entitlements/Runner.app.plist'],
        [...adHoc, '--entitlements', '$entitlements/Runner.app.plist', app],
        [
          'xcodebuild',
          '-exportArchive',
          '-archivePath',
          appPath('build/ios/archive/Runner.xcarchive'),
          '-exportPath',
          ipa,
          '-exportOptionsPlist',
          appPath('build/ios/ExportOptions.plist'),
          '-allowProvisioningUpdates',
          '-authenticationKeyPath',
          credentials.privateKeyPath,
          '-authenticationKeyID',
          'TESTKEY',
          '-authenticationKeyIssuerID',
          'issuer',
        ],
        ['ditto', '-x', '-k', '$ipa/Runner0.ipa', '$ipa/unzipped'],
        [...display, '$payloadApp/PlugIns/Widget.appex'],
        [...plutil, '$ipa/entitlements.plist'],
        [...display, payloadApp],
        [...plutil, '$ipa/entitlements.plist'],
        [
          'xcrun',
          'altool',
          '--upload-package',
          '$ipa/Runner0.ipa',
          '--type',
          'ios',
          '--apple-id',
          '1',
          '--bundle-id',
          'com.example.app',
          '--bundle-version',
          '20',
          '--bundle-short-version-string',
          '1.12.0',
          '--apiKey',
          'TESTKEY',
          '--apiIssuer',
          'issuer',
        ],
      ],
    );
    expect(
      jsonDecode(
        File(
          appPath('build/ios/entitlements/Widget.appex.plist'),
        ).readAsStringSync(),
      ),
      {
        'keychain-access-groups': ['TEAM123.com.example.app.widget'],
      },
    );
    final exportOptions = File(
      appPath('build/ios/ExportOptions.plist'),
    ).readAsStringSync();
    expect(exportOptions, contains('<string>app-store-connect</string>'));
    expect(exportOptions, contains('<string>TEAM123</string>'));
    expect(
      uploadedKey,
      File(credentials.privateKeyPath).readAsStringSync(),
    );
    expect(
      runner.commands.last.workingDirectory,
      isNot(startsWith(appDirectory.path)),
    );
    expect(logs.last, 'Submitted 1.12.0+20 to App Review.');
  });

  test('skips the upload of a build that App Store Connect has', () async {
    final runner = FakeProcessRunner(handle);

    await release(runner, server(isUploaded: true)).run();

    expect(
      runner.commands.map((command) => command.executable),
      isNot(contains('xcrun')),
    );
    expect(logs, contains('The build 1.12.0+20 has been uploaded.'));
  });

  test('throws when the archive has another version', () async {
    info['CFBundleVersion'] = '19';

    await expectLater(
      release(FakeProcessRunner(handle), server()).run(),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          contains('1.12.0+19'),
        ),
      ),
    );
  });

  test('throws when the exported app lacks an entitlement', () async {
    signedEntitlements['Runner.app'] = {'application-identifier': 'x'};
    final runner = FakeProcessRunner(handle);

    await expectLater(
      release(runner, server()).run(),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          contains('aps-environment'),
        ),
      ),
    );
    expect(
      runner.commands.map((command) => command.executable),
      isNot(contains('xcrun')),
    );
  });

  test('replaces an earlier export', () async {
    final runner = FakeProcessRunner(handle);
    File(appPath('build/ios/ipa/Old.ipa')).createSync(recursive: true);
    createDirectories(appPath('build/ios/ipa'), ['unzipped/Payload/Old']);

    await release(runner, server()).run();

    expect(File(appPath('build/ios/ipa/Old.ipa')).existsSync(), isFalse);
  });

  test('throws when the export does not make one IPA', () async {
    exportedIpaCount = 2;

    await expectLater(
      release(FakeProcessRunner(handle), server()).run(),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          contains('2 .ipa files'),
        ),
      ),
    );
  });

  test('throws when the archive does not have one app', () async {
    final runner = FakeProcessRunner((command) {
      final result = handle(command);
      if (command.executable == 'flutter') {
        createDirectories(p.dirname(archivedApp()), ['Other.app']);
      }
      return result;
    });

    await expectLater(
      release(runner, server()).run(),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          contains('2 .app bundles'),
        ),
      ),
    );
  });

  test('throws when xcodebuild shows no targets', () async {
    targets = [];

    await expectLater(
      release(FakeProcessRunner(handle), server()).run(),
      throwsA(isA<ReleaseException>()),
    );
  });

  test('throws when no target builds the app', () async {
    targets.removeAt(0);

    await expectLater(
      release(FakeProcessRunner(handle), server()).run(),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          contains('Runner.app'),
        ),
      ),
    );
  });

  test('throws when the app target has no team', () async {
    (targets.first['buildSettings']! as Map<String, Object?>)
      ..remove('DEVELOPMENT_TEAM')
      ..remove('CODE_SIGN_ENTITLEMENTS');

    await expectLater(
      release(FakeProcessRunner(handle), server()).run(),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          'The app target has no team.',
        ),
      ),
    );
  });

  test('throws for entitlements that use an unknown setting', () async {
    File(
      appPath('ios/Runner/Runner.entitlements'),
    ).writeAsStringSync(r'{"group": "$(UNKNOWN)"}');

    await expectLater(
      release(FakeProcessRunner(handle), server()).run(),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          contains('UNKNOWN'),
        ),
      ),
    );
  });

  test('throws when a locale has no notes', () async {
    File(appPath('metadata/ja/release_notes.txt')).deleteSync();

    await expectLater(
      release(FakeProcessRunner(handle), server()).run(),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          contains('ja'),
        ),
      ),
    );
  });

  test('throws when there is no App Store locale', () async {
    Directory(appPath('metadata')).deleteSync(recursive: true);
    final runner = FakeProcessRunner(handle);

    await expectLater(
      release(runner, server()).run(),
      throwsA(isA<ReleaseException>()),
    );
    expect(runner.commands, isEmpty);
  });
}
