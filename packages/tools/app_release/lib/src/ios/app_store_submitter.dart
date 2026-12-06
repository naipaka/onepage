import '../release_exception.dart';
import 'app_store_connect_client.dart';

/// {@template app_release.AppStoreSubmitter}
/// Finds the uploaded build on App Store Connect and submits it for review.
///
/// Every step checks the state on App Store Connect first, so running the
/// release again after a failure continues from the step that failed.
/// {@endtemplate}
final class AppStoreSubmitter {
  /// {@macro app_release.AppStoreSubmitter}
  const new({
    required this.client,
    required this.log,
    required this.wait,
  });

  /// The client of the App Store Connect API.
  final AppStoreConnectClient client;

  /// Prints a line of progress.
  final void Function(String message) log;

  /// Waits for the given time before checking a state again.
  final Future<void> Function(Duration duration) wait;

  /// How often [waitForValidBuild] checks the build.
  static const buildCheckInterval = Duration(seconds: 30);

  /// How many times [waitForValidBuild] checks the build. Apple usually
  /// processes a build within half an hour.
  static const buildCheckCount = 120;

  /// The release type of the submitted version. Use `MANUAL` to release the
  /// version by hand after it is approved.
  static const releaseType = 'AFTER_APPROVAL';

  /// The states of a version whose build and notes can still change.
  static const _editableVersionStates = {
    'PREPARE_FOR_SUBMISSION',
    'READY_FOR_REVIEW',
    'DEVELOPER_REJECTED',
    'REJECTED',
    'METADATA_REJECTED',
    'INVALID_BINARY',
  };

  /// Returns the ID of the app with [bundleId].
  Future<String> findAppId(String bundleId) async {
    final response = await client.get('/v1/apps', {
      'filter[bundleId]': bundleId,
    });
    for (final app in _data(response)) {
      if (_attributes(app)['bundleId'] == bundleId) {
        return _id(app);
      }
    }
    throw ReleaseException('App Store Connect has no app $bundleId.');
  }

  /// Returns the ID of the build [buildNumber] of [version], or null when it
  /// has not been uploaded.
  Future<String?> findBuildId({
    required String appId,
    required String version,
    required String buildNumber,
  }) async {
    final build = await _findBuild(
      appId: appId,
      version: version,
      buildNumber: buildNumber,
    );
    return build == null ? null : _id(build);
  }

  /// Waits until Apple has processed the build [buildNumber] of [version] and
  /// returns its ID.
  Future<String> waitForValidBuild({
    required String appId,
    required String version,
    required String buildNumber,
  }) async {
    for (var count = 0; count < buildCheckCount; count++) {
      final build = await _findBuild(
        appId: appId,
        version: version,
        buildNumber: buildNumber,
      );
      if (build != null) {
        switch (_attributes(build)['processingState']) {
          case 'VALID':
            return _id(build);
          case final state && ('FAILED' || 'INVALID'):
            throw ReleaseException(
              'Apple could not process the build $version ($buildNumber): '
              '$state.',
            );
        }
      }
      log('Waiting for Apple to process the build $version ($buildNumber)...');
      await wait(buildCheckInterval);
    }
    throw ReleaseException(
      'Apple did not finish processing the build $version ($buildNumber).',
    );
  }

  /// Submits the build [buildId] as [version] for review, with
  /// [notesByLocale] as its "What's New".
  ///
  /// Does nothing when the version has been submitted with this build.
  Future<void> submit({
    required String appId,
    required String version,
    required String buildId,
    required Map<String, String> notesByLocale,
  }) async {
    final existing = await _findVersion(appId, version);
    if (existing != null) {
      final state = _attributes(existing)['appVersionState'];
      if (!_editableVersionStates.contains(state)) {
        if (await _buildIdOf(_id(existing)) == buildId) {
          log('The version $version has been submitted with this build.');
          return;
        }
        throw ReleaseException(
          'The version $version is $state with another build. Cancel its '
          'submission on App Store Connect to submit this build.',
        );
      }
    }
    final versionId = _id(existing ?? await _editableVersion(appId, version));

    final submissions = await _openSubmissions(appId);
    Json? draft;
    for (final submission in submissions) {
      final state = _attributes(submission)['state'];
      final isThisVersion = _versionIdOf(submission) == versionId;
      switch (state) {
        case 'READY_FOR_REVIEW':
          draft = submission;
        case 'UNRESOLVED_ISSUES' when isThisVersion:
          // A rejected submission takes no new items, so it is canceled and
          // a new submission is created.
          await _cancel(_id(submission));
        default:
          throw ReleaseException(
            'Another submission is $state. Finish it on App Store Connect '
            'before submitting $version.',
          );
      }
    }

    log('Updating the version $version...');
    await client.patch('/v1/appStoreVersions/$versionId', {
      'data': {
        'type': 'appStoreVersions',
        'id': versionId,
        'attributes': {'releaseType': releaseType},
        'relationships': {
          'build': {
            'data': {'type': 'builds', 'id': buildId},
          },
        },
      },
    });
    await _updateNotes(versionId, notesByLocale);

    if (draft == null) {
      draft = _single(
        await client.post('/v1/reviewSubmissions', {
          'data': {
            'type': 'reviewSubmissions',
            'attributes': {'platform': 'IOS'},
            'relationships': {
              'app': {
                'data': {'type': 'apps', 'id': appId},
              },
            },
          },
        }),
      );
      await _addItem(_id(draft), versionId);
    } else if (_versionIdOf(draft) != versionId) {
      if (_itemCountOf(draft) > 0) {
        throw ReleaseException(
          'A draft submission has other items. Remove them on App Store '
          'Connect before submitting $version.',
        );
      }
      await _addItem(_id(draft), versionId);
    }

    await _waitUntilReadyForReview(versionId);
    log('Submitting the version $version for review...');
    await client.patch('/v1/reviewSubmissions/${_id(draft)}', {
      'data': {
        'type': 'reviewSubmissions',
        'id': _id(draft),
        'attributes': {'submitted': true},
      },
    });
  }

  Future<Json?> _findBuild({
    required String appId,
    required String version,
    required String buildNumber,
  }) async {
    final response = await client.get('/v1/builds', {
      'filter[app]': appId,
      'filter[preReleaseVersion.version]': version,
      'filter[preReleaseVersion.platform]': 'IOS',
      'filter[version]': buildNumber,
      'filter[processingState]': 'PROCESSING,FAILED,INVALID,VALID',
    });
    final builds = _data(response);
    return builds.isEmpty ? null : builds.first;
  }

  Future<Json?> _findVersion(String appId, String version) async {
    final response = await client.get('/v1/apps/$appId/appStoreVersions', {
      'filter[platform]': 'IOS',
      'filter[versionString]': version,
    });
    final versions = _data(response);
    return versions.isEmpty ? null : versions.first;
  }

  /// Returns the version that can still change, renamed to [version], or a
  /// new version when there is none. App Store Connect allows one such
  /// version at a time.
  Future<Json> _editableVersion(String appId, String version) async {
    final response = await client.get('/v1/apps/$appId/appStoreVersions', {
      'filter[platform]': 'IOS',
      'filter[appVersionState]': _editableVersionStates.join(','),
    });
    final versions = _data(response);
    if (versions.isNotEmpty) {
      final id = _id(versions.first);
      log(
        'Renaming the version ${_attributes(versions.first)['versionString']} '
        'to $version...',
      );
      return _single(
        await client.patch('/v1/appStoreVersions/$id', {
          'data': {
            'type': 'appStoreVersions',
            'id': id,
            'attributes': {'versionString': version},
          },
        }),
      );
    }
    log('Creating the version $version...');
    return _single(
      await client.post('/v1/appStoreVersions', {
        'data': {
          'type': 'appStoreVersions',
          'attributes': {
            'platform': 'IOS',
            'versionString': version,
            'releaseType': releaseType,
          },
          'relationships': {
            'app': {
              'data': {'type': 'apps', 'id': appId},
            },
          },
        },
      }),
    );
  }

  Future<String?> _buildIdOf(String versionId) async {
    final response = await client.get('/v1/appStoreVersions/$versionId/build');
    final build = response['data'];
    return build is Json ? _id(build) : null;
  }

  Future<void> _updateNotes(
    String versionId,
    Map<String, String> notesByLocale,
  ) async {
    final response = await client.get(
      '/v1/appStoreVersions/$versionId/appStoreVersionLocalizations',
    );
    final localizationIds = {
      for (final localization in _data(response))
        _attributes(localization)['locale']: _id(localization),
    };
    for (final MapEntry(key: locale, value: notes) in notesByLocale.entries) {
      final id = localizationIds[locale];
      if (id == null) {
        throw ReleaseException(
          'App Store Connect has no localization $locale for the version.',
        );
      }
      await client.patch('/v1/appStoreVersionLocalizations/$id', {
        'data': {
          'type': 'appStoreVersionLocalizations',
          'id': id,
          'attributes': {'whatsNew': notes},
        },
      });
    }
  }

  Future<List<Json>> _openSubmissions(String appId) async {
    final response = await client.get('/v1/apps/$appId/reviewSubmissions', {
      'filter[platform]': 'IOS',
      'filter[state]':
          'READY_FOR_REVIEW,WAITING_FOR_REVIEW,IN_REVIEW,UNRESOLVED_ISSUES',
      'include': 'appStoreVersionForReview,items',
    });
    return _data(response);
  }

  Future<void> _cancel(String submissionId) async {
    log('Canceling the rejected submission...');
    await client.patch('/v1/reviewSubmissions/$submissionId', {
      'data': {
        'type': 'reviewSubmissions',
        'id': submissionId,
        'attributes': {'canceled': true},
      },
    });
    for (var count = 0; count < 20; count++) {
      final submission = _single(
        await client.get('/v1/reviewSubmissions/$submissionId'),
      );
      if (_attributes(submission)['state'] == 'COMPLETE') {
        return;
      }
      await wait(const Duration(seconds: 15));
    }
    throw const ReleaseException(
      'The rejected submission was not canceled. Check it on App Store '
      'Connect.',
    );
  }

  /// Waits until the version added to the submission is ready for review,
  /// which App Store Connect takes a moment to show.
  Future<void> _waitUntilReadyForReview(String versionId) async {
    for (var count = 0; count < 10; count++) {
      final version = _single(
        await client.get('/v1/appStoreVersions/$versionId'),
      );
      if (_attributes(version)['appVersionState'] == 'READY_FOR_REVIEW') {
        return;
      }
      await wait(const Duration(seconds: 15));
    }
  }

  Future<void> _addItem(String submissionId, String versionId) =>
      client.post('/v1/reviewSubmissionItems', {
        'data': {
          'type': 'reviewSubmissionItems',
          'relationships': {
            'reviewSubmission': {
              'data': {'type': 'reviewSubmissions', 'id': submissionId},
            },
            'appStoreVersion': {
              'data': {'type': 'appStoreVersions', 'id': versionId},
            },
          },
        },
      });

  static String? _versionIdOf(Json submission) {
    final relationship = _relationships(
      submission,
    )['appStoreVersionForReview'];
    final data = relationship is Json ? relationship['data'] : null;
    return data is Json ? _id(data) : null;
  }

  static int _itemCountOf(Json submission) {
    final relationship = _relationships(submission)['items'];
    final data = relationship is Json ? relationship['data'] : null;
    return data is List ? data.length : 0;
  }

  static List<Json> _data(Json response) =>
      (response['data']! as List).cast<Json>();

  static Json _single(Json response) => response['data']! as Json;

  static String _id(Json resource) => resource['id']! as String;

  static Json _attributes(Json resource) =>
      resource['attributes'] as Json? ?? {};

  static Json _relationships(Json resource) =>
      resource['relationships'] as Json? ?? {};
}
