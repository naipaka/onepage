import 'dart:io';

import 'package:app_release/src/app_version.dart';
import 'package:app_release/src/release_exception.dart';
import 'package:app_release/src/release_notes.dart';
import 'package:app_release/src/release_preparer.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';
import 'package:test/test.dart';

void main() {
  late Directory directory;
  late File pubspec;
  late ReleaseNotes releaseNotes;
  late ReleasePreparer preparer;

  void writeFile(String path, String text) =>
      File(p.join(directory.path, 'metadata', path))
        ..createSync(recursive: true)
        ..writeAsStringSync(text);

  String? readFile(String path) {
    final file = File(p.join(directory.path, 'metadata', path));
    return file.existsSync() ? file.readAsStringSync() : null;
  }

  setUp(() {
    directory = Directory.systemTemp.createTempSync('release_preparer_test');
    pubspec = File(p.join(directory.path, 'pubspec.yaml'))
      ..writeAsStringSync('name: app\nversion: 1.11.0+19\n');
    writeFile('ja/release_notes.txt', '前のバージョン\n');
    writeFile('en-US/release_notes.txt', 'Previous\n');
    writeFile('review_information/notes.txt', 'Not a locale.\n');
    writeFile('android/ja-JP/changelogs/19.txt', '前のバージョン\n');
    writeFile('android/en-US/changelogs/19.txt', 'Previous\n');
    releaseNotes = ReleaseNotes(Directory(p.join(directory.path, 'metadata')));
    preparer = ReleasePreparer(
      pubspec: PubspecFile(pubspec),
      releaseNotes: releaseNotes,
    );
  });

  tearDown(() => directory.deleteSync(recursive: true));

  test('lists the locales of each store', () {
    expect(releaseNotes.appStoreLocales, ['en-US', 'ja']);
    expect(releaseNotes.googlePlayLocales, ['en-US', 'ja-JP']);
  });

  test('raises the version and writes the given notes for both stores', () {
    final next = preparer.prepare(
      version: Version(1, 12, 0),
      notesByLanguage: {'ja': '・検索\n・写真', 'en': '- Search\n- Photos'},
    );

    expect(next.toString(), '1.12.0+20');
    expect(pubspec.readAsStringSync(), 'name: app\nversion: 1.12.0+20\n');
    expect(readFile('ja/release_notes.txt'), '・検索\n・写真\n');
    expect(readFile('en-US/release_notes.txt'), '- Search\n- Photos\n');
    expect(readFile('android/ja-JP/changelogs/20.txt'), '・検索\n・写真\n');
    expect(readFile('android/en-US/changelogs/20.txt'), '- Search\n- Photos\n');
  });

  test('throws for a new version without the notes of a language', () {
    expect(
      () => preparer.prepare(
        version: Version(1, 12, 0),
        notesByLanguage: {'en': 'Search'},
      ),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          'The new version 1.12.0 needs the notes of ja.',
        ),
      ),
    );
    expect(readFile('en-US/release_notes.txt'), 'Previous\n');
    expect(pubspec.readAsStringSync(), 'name: app\nversion: 1.11.0+19\n');
  });

  test('replaces the notes of the given language of the same version', () {
    preparer.prepare(version: null, notesByLanguage: {'en': 'Search'});

    expect(readFile('ja/release_notes.txt'), '前のバージョン\n');
    expect(readFile('android/ja-JP/changelogs/20.txt'), '前のバージョン\n');
    expect(readFile('en-US/release_notes.txt'), 'Search\n');
    expect(readFile('android/en-US/changelogs/20.txt'), 'Search\n');
  });

  test('keeps the notes of the current version given no notes', () {
    final next = preparer.prepare(version: null, notesByLanguage: {});

    expect(next.toString(), '1.11.0+20');
    expect(readFile('ja/release_notes.txt'), '前のバージョン\n');
    expect(readFile('en-US/release_notes.txt'), 'Previous\n');
    expect(readFile('android/ja-JP/changelogs/20.txt'), '前のバージョン\n');
    expect(readFile('android/en-US/changelogs/20.txt'), 'Previous\n');
  });

  test('throws when the current version has no notes of a locale', () {
    File(
      p.join(directory.path, 'metadata', 'android/en-US/changelogs/19.txt'),
    ).deleteSync();

    expect(
      () => preparer.prepare(version: null, notesByLanguage: {}),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          contains('en-US'),
        ),
      ),
    );
  });

  test('keeps the version when given the current version', () {
    writeFile('ja/release_notes.txt', '検索\n');

    final next = preparer.prepare(
      version: Version(1, 11, 0),
      notesByLanguage: {},
    );

    expect(next.toString(), '1.11.0+20');
    expect(readFile('ja/release_notes.txt'), '検索\n');
  });

  test('throws for a version lower than the current one', () {
    expect(
      () => preparer.prepare(version: Version(1, 10, 0), notesByLanguage: {}),
      throwsA(isA<ReleaseException>()),
    );
    expect(pubspec.readAsStringSync(), 'name: app\nversion: 1.11.0+19\n');
  });

  test('throws for notes of a language with no locale', () {
    expect(
      () => preparer.prepare(version: null, notesByLanguage: {'fr': 'Salut'}),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          contains('fr'),
        ),
      ),
    );
  });

  test('throws for empty notes', () {
    expect(
      () => preparer.prepare(version: null, notesByLanguage: {'ja': ' \n'}),
      throwsA(isA<ReleaseException>()),
    );
  });

  test('throws for notes longer than Google Play allows, writing nothing', () {
    expect(
      () => preparer.prepare(
        version: Version(1, 12, 0),
        notesByLanguage: {
          'ja': 'あ' * (ReleaseNotes.googlePlayMaxLength + 1),
          'en': 'Search',
        },
      ),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          contains('Google Play'),
        ),
      ),
    );
    expect(readFile('ja/release_notes.txt'), '前のバージョン\n');
    expect(pubspec.readAsStringSync(), 'name: app\nversion: 1.11.0+19\n');
  });

  test('throws for notes longer than the App Store allows', () {
    writeFile(
      'ja/release_notes.txt',
      'あ' * (ReleaseNotes.appStoreMaxLength + 1),
    );

    expect(
      () => preparer.prepare(version: null, notesByLanguage: {}),
      throwsA(
        isA<ReleaseException>().having(
          (e) => e.message,
          'message',
          contains('App Store'),
        ),
      ),
    );
  });

  test('has no locales without a metadata folder', () {
    final empty = ReleaseNotes(Directory(p.join(directory.path, 'none')));

    expect(empty.appStoreLocales, isEmpty);
    expect(empty.googlePlayLocales, isEmpty);
  });
}
