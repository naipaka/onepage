import 'dart:io';

import 'package:path/path.dart' as p;

import 'release_exception.dart';

/// {@template app_release.ReleaseNotes}
/// The release notes of the app, kept in the layout of fastlane's metadata
/// folder:
///
/// ```text
/// metadata/
///   <App Store locale>/
///     release_notes.txt          The notes of the version being released
///     default_release_notes.txt  The notes of a version given no notes
///   android/<Google Play locale>/changelogs/
///     <build number>.txt         The notes of each build
///     default.txt                The notes of a version given no notes
/// ```
///
/// The locales are the names of the folders.
/// {@endtemplate}
final class ReleaseNotes {
  /// {@macro app_release.ReleaseNotes}
  const new(this.directory);

  /// The `metadata` folder.
  final Directory directory;

  /// The most characters of the "What's New" text of the App Store.
  static const appStoreMaxLength = 4000;

  /// The most characters of the release notes of Google Play.
  static const googlePlayMaxLength = 500;

  /// The folders of fastlane's metadata layout that are not App Store
  /// locales.
  static const _nonLocaleFolders = {
    'android',
    'default',
    'review_information',
    'trade_representative_contact_information',
  };

  /// The language of [locale], such as `ja` for `ja-JP`.
  static String languageOf(String locale) =>
      locale.split('-').first.toLowerCase();

  /// The App Store locales, such as `ja` and `en-US`.
  List<String> get appStoreLocales => [
    for (final name in _folderNames(directory))
      if (!_nonLocaleFolders.contains(name)) name,
  ];

  /// The Google Play locales, such as `ja-JP` and `en-US`.
  List<String> get googlePlayLocales =>
      _folderNames(Directory(p.join(directory.path, 'android')));

  /// The App Store notes of [locale], or null when there are none.
  String? readAppStore(String locale) =>
      _read(_appStoreFile(locale, 'release_notes'));

  /// The App Store notes of [locale] for a version given no notes.
  String readAppStoreDefault(String locale) =>
      _readRequired(_appStoreFile(locale, 'default_release_notes'));

  /// Writes the App Store notes of [locale].
  void writeAppStore(String locale, String text) =>
      _write(_appStoreFile(locale, 'release_notes'), text);

  /// The Google Play notes of [locale] for [buildNumber], or null when there
  /// are none.
  String? readGooglePlay(String locale, int buildNumber) =>
      _read(_changelogFile(locale, '$buildNumber'));

  /// The Google Play notes of [locale] for a version given no notes.
  String readGooglePlayDefault(String locale) =>
      _readRequired(_changelogFile(locale, 'default'));

  /// Writes the Google Play notes of [locale] for [buildNumber].
  void writeGooglePlay(String locale, int buildNumber, String text) =>
      _write(_changelogFile(locale, '$buildNumber'), text);

  File _appStoreFile(String locale, String name) =>
      File(p.join(directory.path, locale, '$name.txt'));

  File _changelogFile(String locale, String name) => File(
    p.join(directory.path, 'android', locale, 'changelogs', '$name.txt'),
  );

  static List<String> _folderNames(Directory directory) {
    if (!directory.existsSync()) {
      return [];
    }
    return [
      for (final entity in directory.listSync())
        if (entity is Directory) p.basename(entity.path),
    ]..sort();
  }

  static String? _read(File file) =>
      file.existsSync() ? file.readAsStringSync().trimRight() : null;

  static String _readRequired(File file) {
    final text = _read(file);
    if (text == null) {
      throw ReleaseException('${file.path} does not exist.');
    }
    return text;
  }

  static void _write(File file, String text) {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('${text.trimRight()}\n');
  }
}
