import 'dart:io';

import 'package:googleapis/androidpublisher/v3.dart';

/// {@template app_release.GooglePlayPublisher}
/// Uploads an Android App Bundle to the production track of Google Play,
/// which sends it for review.
///
/// The changes go into one edit, which Google Play applies all at once when
/// it is committed, so a failure leaves nothing half done; an edit that is
/// not committed expires by itself. Running the release again after a
/// failure starts a new edit, and skips the upload when Google Play has the
/// bundle.
/// {@endtemplate}
final class GooglePlayPublisher {
  /// {@macro app_release.GooglePlayPublisher}
  const new({required this.api, required this.log});

  /// The Google Play Developer API.
  final AndroidPublisherApi api;

  /// Prints a line of progress.
  final void Function(String message) log;

  /// The track that the release goes to.
  static const track = 'production';

  /// Releases [bundle] as [versionCode] of [packageName] to everyone on the
  /// production track, with [notesByLocale] as its release notes.
  ///
  /// Releasing to everyone happens as soon as Google Play approves the
  /// release. To publish it by hand after approval, turn on managed
  /// publishing in Play Console, which the API cannot change.
  Future<void> publish({
    required String packageName,
    required File bundle,
    required int versionCode,
    required String versionName,
    required Map<String, String> notesByLocale,
  }) async {
    final edits = api.edits;
    final edit = await edits.insert(AppEdit(), packageName);
    final editId = edit.id!;
    final current = await edits.tracks.get(packageName, editId, track);
    final isReleased = (current.releases ?? []).any(
      (release) => release.versionCodes?.contains('$versionCode') ?? false,
    );
    if (isReleased) {
      log('The $track track has $versionName ($versionCode).');
      await edits.delete(packageName, editId);
      return;
    }

    final bundles = await edits.bundles.list(packageName, editId);
    final isUploaded = (bundles.bundles ?? []).any(
      (uploaded) => uploaded.versionCode == versionCode,
    );
    if (isUploaded) {
      log('Google Play has $versionName ($versionCode).');
    } else {
      log('Uploading $versionName ($versionCode) to Google Play...');
      await edits.bundles.upload(
        packageName,
        editId,
        uploadMedia: Media(bundle.openRead(), bundle.lengthSync()),
        uploadOptions: ResumableUploadOptions(),
      );
    }

    log('Releasing $versionName ($versionCode) on the $track track...');
    await edits.tracks.update(
      Track(
        track: track,
        releases: [
          TrackRelease(
            name: versionName,
            versionCodes: ['$versionCode'],
            status: 'completed',
            releaseNotes: [
              for (final MapEntry(key: language, value: text)
                  in notesByLocale.entries)
                LocalizedText(language: language, text: text),
            ],
          ),
        ],
      ),
      packageName,
      editId,
      track,
    );
    await edits.commit(packageName, editId);
  }
}
