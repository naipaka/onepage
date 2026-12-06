import 'dart:io';

import 'package:app_release/src/app_version.dart';
import 'package:app_release/src/release_exception.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';
import 'package:test/test.dart';

void main() {
  group('AppVersion', () {
    test('parses a version with a build number', () {
      final version = AppVersion.parse('1.12.0+21');

      expect(version.version, Version(1, 12, 0));
      expect(version.buildNumber, 21);
      expect(version.toString(), '1.12.0+21');
    });

    test('throws for a version without a build number', () {
      expect(
        () => AppVersion.parse('1.12.0'),
        throwsA(
          isA<ReleaseException>().having(
            (e) => e.message,
            'message',
            contains('1.12.0'),
          ),
        ),
      );
    });
  });

  group('PubspecFile', () {
    late Directory directory;
    late File file;

    setUp(() {
      directory = Directory.systemTemp.createTempSync('app_version_test');
      file = File(p.join(directory.path, 'pubspec.yaml'));
    });

    tearDown(() => directory.deleteSync(recursive: true));

    test('reads the version', () {
      file.writeAsStringSync('name: app\nversion: 1.11.0+19\n');

      expect(PubspecFile(file).readVersion().toString(), '1.11.0+19');
    });

    test('throws when there is no version', () {
      file.writeAsStringSync('name: app\n');

      expect(
        () => PubspecFile(file).readVersion(),
        throwsA(isA<ReleaseException>()),
      );
    });

    test('writes the version and keeps the rest of the file', () {
      file.writeAsStringSync(
        '# The app.\nname: app\nversion: 1.11.0+19 # Raised by app_release.\n'
        '\nenvironment:\n  sdk: ^3.14.0\n',
      );

      PubspecFile(
        file,
      ).writeVersion(AppVersion(version: Version(1, 12, 0), buildNumber: 20));

      expect(
        file.readAsStringSync(),
        '# The app.\nname: app\nversion: 1.12.0+20 # Raised by app_release.\n'
        '\nenvironment:\n  sdk: ^3.14.0\n',
      );
    });
  });
}
