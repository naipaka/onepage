import 'package:pub_semver/pub_semver.dart';

import 'app_version.dart';
import 'release_exception.dart';
import 'release_notes.dart';

/// {@template app_release.ReleasePreparer}
/// Raises the version of the app and writes its release notes, for the pull
/// request that releases it.
///
/// The notes are written for both stores, so that a version released to one
/// store first keeps the same notes when it is released to the other.
/// {@endtemplate}
final class ReleasePreparer {
  /// {@macro app_release.ReleasePreparer}
  const new({required this.pubspec, required this.releaseNotes});

  /// The `pubspec.yaml` of the app.
  final PubspecFile pubspec;

  /// The release notes of the app.
  final ReleaseNotes releaseNotes;

  /// Raises the build number by one and writes the release notes, and returns
  /// the new version.
  ///
  /// [version] becomes the new version when given, and the version stays the
  /// same otherwise. [notesByLanguage] has the notes of each language, such
  /// as `ja`, which are written for every locale of that language. A new
  /// version needs notes for every language, and a locale given no notes
  /// keeps the notes of the current version when the version stays the same.
  AppVersion prepare({
    required Version? version,
    required Map<String, String> notesByLanguage,
  }) {
    final current = pubspec.readVersion();
    final nextVersion = version ?? current.version;
    if (nextVersion < current.version) {
      throw ReleaseException(
        'The version $nextVersion is lower than the current version '
        '${current.version}.',
      );
    }
    final next = AppVersion(
      version: nextVersion,
      buildNumber: current.buildNumber + 1,
    );
    final isNewVersion = nextVersion != current.version;

    final appStoreLocales = releaseNotes.appStoreLocales;
    final googlePlayLocales = releaseNotes.googlePlayLocales;
    final languages = {
      for (final locale in [...appStoreLocales, ...googlePlayLocales])
        ReleaseNotes.languageOf(locale),
    };
    for (final MapEntry(key: language, value: notes)
        in notesByLanguage.entries) {
      if (!languages.contains(language)) {
        throw ReleaseException(
          'No locale of the metadata folder has the language $language.',
        );
      }
      if (notes.trim().isEmpty) {
        throw ReleaseException('The notes of $language are empty.');
      }
    }

    String notesOf(String locale, String? Function() current) {
      final language = ReleaseNotes.languageOf(locale);
      final notes = notesByLanguage[language];
      if (notes != null) {
        return notes;
      }
      if (isNewVersion) {
        throw ReleaseException(
          'The new version $nextVersion needs the notes of $language.',
        );
      }
      return current() ??
          (throw ReleaseException(
            'The current version has no notes of $locale. Give the notes of '
            '$language.',
          ));
    }

    final appStoreNotes = {
      for (final locale in appStoreLocales)
        locale: notesOf(locale, () => releaseNotes.readAppStore(locale)),
    };
    final googlePlayNotes = {
      for (final locale in googlePlayLocales)
        locale: notesOf(
          locale,
          () => releaseNotes.readGooglePlay(locale, current.buildNumber),
        ),
    };
    _checkLength(appStoreNotes, 'App Store', ReleaseNotes.appStoreMaxLength);
    _checkLength(
      googlePlayNotes,
      'Google Play',
      ReleaseNotes.googlePlayMaxLength,
    );

    for (final MapEntry(key: locale, value: notes) in appStoreNotes.entries) {
      releaseNotes.writeAppStore(locale, notes);
    }
    for (final MapEntry(key: locale, value: notes) in googlePlayNotes.entries) {
      releaseNotes.writeGooglePlay(locale, next.buildNumber, notes);
    }
    pubspec.writeVersion(next);
    return next;
  }

  static void _checkLength(
    Map<String, String> notesByLocale,
    String store,
    int maxLength,
  ) {
    for (final MapEntry(key: locale, value: notes) in notesByLocale.entries) {
      if (notes.length > maxLength) {
        throw ReleaseException(
          'The $store notes of $locale have ${notes.length} characters, '
          'more than $maxLength.',
        );
      }
    }
  }
}
