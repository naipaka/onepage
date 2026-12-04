import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../app_version.dart';
import '../process_runner.dart';
import '../release_exception.dart';
import '../release_notes.dart';
import 'app_store_connect_client.dart';
import 'app_store_submitter.dart';

/// {@template app_release.IosRelease}
/// Builds the iOS app, signs it for the App Store, uploads it to App Store
/// Connect, and submits it for review.
///
/// Xcode's automatic signing creates an Apple Development certificate on each
/// machine that signs, and a fresh CI runner has none of the earlier ones, so
/// an archive signed on CI fails on the next run with "the private key is not
/// installed". The archive is therefore built without signing and signed at
/// the export with cloud signing, which uses the distribution certificate
/// that Apple keeps for the team and renews by itself.
///
/// An archive built without signing has no entitlements, and the export keeps
/// only the entitlements in the archive's signatures. So each bundle is first
/// signed ad hoc with the entitlements of its target, and the exported IPA is
/// checked to have every entitlement before it is uploaded. When Flutter can
/// archive with cloud signing by itself (Flutter issue 129075), these steps
/// can go.
/// {@endtemplate}
final class IosRelease {
  /// {@macro app_release.IosRelease}
  const new({
    required this.appDirectory,
    required this.dartDefineFile,
    required this.credentials,
    required this.submitter,
    required this.processRunner,
    required this.flutter,
    required this.log,
  });

  /// The folder of the Flutter app.
  final Directory appDirectory;

  /// The `--dart-define-from-file` of the release build, relative to
  /// [appDirectory].
  final String dartDefineFile;

  /// The App Store Connect API key used to sign, upload, and submit.
  final AppStoreConnectCredentials credentials;

  /// Submits the uploaded build for review.
  final AppStoreSubmitter submitter;

  /// Runs the external commands.
  final ProcessRunner processRunner;

  /// The path of the `flutter` command.
  final String flutter;

  /// Prints a line of progress.
  final void Function(String message) log;

  String get _buildPath => p.join(appDirectory.path, 'build', 'ios');

  /// Builds, uploads, and submits the version in `pubspec.yaml`.
  Future<void> run() async {
    final version = PubspecFile(
      File(p.join(appDirectory.path, 'pubspec.yaml')),
    ).readVersion();
    final notesByLocale = _notes();

    log('Building the archive of $version...');
    await processRunner.stream(flutter, [
      'build',
      'ipa',
      '--release',
      '--no-codesign',
      '--dart-define-from-file=$dartDefineFile',
    ], workingDirectory: appDirectory.path);
    final archive = Directory(
      p.join(_buildPath, 'archive', 'Runner.xcarchive'),
    );
    final app = _single(
      Directory(p.join(archive.path, 'Products', 'Applications')),
      '.app',
    );

    final info = await _readPlist(p.join(app.path, 'Info.plist'));
    final bundleId = info['CFBundleIdentifier']! as String;
    final shortVersion = info['CFBundleShortVersionString']! as String;
    final buildNumber = info['CFBundleVersion']! as String;
    if ('$shortVersion+$buildNumber' != version.toString()) {
      throw ReleaseException(
        'The archive is $shortVersion+$buildNumber, but pubspec.yaml has '
        '$version.',
      );
    }

    final targets = await _targetSettings();
    final entitlements = <String, Map<String, Object?>>{};
    await _signAdHoc(app, targets, entitlements);

    final appTarget =
        targets[p.basename(app.path)] ??
        (throw ReleaseException(
          'No target of the Runner scheme builds ${p.basename(app.path)}.',
        ));
    final ipa = await _export(archive, teamId: appTarget.team);
    await _checkEntitlements(ipa, entitlements);

    final appId = await submitter.findAppId(bundleId);
    final uploadedBuildId = await submitter.findBuildId(
      appId: appId,
      version: shortVersion,
      buildNumber: buildNumber,
    );
    if (uploadedBuildId == null) {
      await _upload(
        ipa,
        appId: appId,
        bundleId: bundleId,
        version: shortVersion,
        buildNumber: buildNumber,
      );
    } else {
      log('The build $version has been uploaded.');
    }
    final buildId = await submitter.waitForValidBuild(
      appId: appId,
      version: shortVersion,
      buildNumber: buildNumber,
    );
    await submitter.submit(
      appId: appId,
      version: shortVersion,
      buildId: buildId,
      notesByLocale: notesByLocale,
    );
    log('Submitted $version to App Review.');
  }

  Map<String, String> _notes() {
    final releaseNotes = ReleaseNotes(
      Directory(p.join(appDirectory.path, 'metadata')),
    );
    final locales = releaseNotes.appStoreLocales;
    if (locales.isEmpty) {
      throw ReleaseException(
        '${releaseNotes.directory.path} has no App Store locale.',
      );
    }
    return {
      for (final locale in locales)
        locale:
            releaseNotes.readAppStore(locale) ??
            (throw ReleaseException(
              'The App Store notes of $locale are missing.',
            )),
    };
  }

  /// The build settings of the targets of the Runner scheme, by the file name
  /// of their products, such as `Runner.app`.
  Future<Map<String, _TargetSettings>> _targetSettings() async {
    final output = await processRunner.capture('xcodebuild', [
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
    ], workingDirectory: appDirectory.path);
    final targets = <String, _TargetSettings>{};
    for (final target in (jsonDecode(output) as List).cast<Json>()) {
      final settings = (target['buildSettings']! as Json)
          .cast<String, String>();
      final productName = settings['FULL_PRODUCT_NAME'];
      if (productName != null) {
        targets[productName] = _TargetSettings(settings);
      }
    }
    if (targets.isEmpty) {
      throw const ReleaseException('xcodebuild showed no targets.');
    }
    return targets;
  }

  /// Signs [bundle] ad hoc, the bundles inside it first, as `codesign` needs.
  /// Adds the entitlements of each bundle to [entitlements] by its path in
  /// the app.
  Future<void> _signAdHoc(
    Directory bundle,
    Map<String, _TargetSettings> targets,
    Map<String, Map<String, Object?>> entitlements, {
    String relativePath = '',
  }) async {
    for (final folder in ['Frameworks', 'PlugIns', 'Extensions']) {
      final directory = Directory(p.join(bundle.path, folder));
      if (!directory.existsSync()) {
        continue;
      }
      final nested = directory.listSync()
        ..sort((a, b) => a.path.compareTo(b.path));
      for (final entity in nested) {
        final name = p.basename(entity.path);
        final path = p.join(relativePath, folder, name);
        if (entity is Directory && !name.endsWith('.bundle')) {
          await _signAdHoc(entity, targets, entitlements, relativePath: path);
        } else if (name.endsWith('.dylib')) {
          await processRunner.capture('codesign', [
            '--force',
            '--sign',
            '-',
            entity.path,
          ]);
        }
      }
    }

    final target = targets[p.basename(bundle.path)];
    final entitlementsPath = target?.entitlementsPath;
    if (target == null || entitlementsPath == null) {
      await processRunner.capture('codesign', [
        '--force',
        '--sign',
        '-',
        bundle.path,
      ]);
      return;
    }
    final source = File(p.join(target.projectDirectory, entitlementsPath));
    final expanded =
        File(
            p.join(
              _buildPath,
              'entitlements',
              '${p.basename(bundle.path)}.plist',
            ),
          )
          ..createSync(recursive: true)
          ..writeAsStringSync(target.expand(source.readAsStringSync()));
    entitlements[relativePath] = await _readPlist(expanded.path);
    log('Signing ${p.basename(bundle.path)} ad hoc with its entitlements...');
    await processRunner.capture('codesign', [
      '--force',
      '--sign',
      '-',
      '--entitlements',
      expanded.path,
      bundle.path,
    ]);
  }

  Future<File> _export(Directory archive, {required String teamId}) async {
    final exportDirectory = Directory(p.join(_buildPath, 'ipa'));
    if (exportDirectory.existsSync()) {
      exportDirectory.deleteSync(recursive: true);
    }
    final options = File(p.join(_buildPath, 'ExportOptions.plist'))
      ..writeAsStringSync(_exportOptions(teamId));
    log('Exporting the IPA with cloud signing...');
    await processRunner.stream('xcodebuild', [
      '-exportArchive',
      '-archivePath',
      archive.path,
      '-exportPath',
      exportDirectory.path,
      '-exportOptionsPlist',
      options.path,
      '-allowProvisioningUpdates',
      '-authenticationKeyPath',
      p.absolute(credentials.privateKeyPath),
      '-authenticationKeyID',
      credentials.keyId,
      '-authenticationKeyIssuerID',
      credentials.issuerId,
    ]);
    return _singleFile(exportDirectory, '.ipa');
  }

  static String _exportOptions(String teamId) =>
      '''
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>destination</key>
	<string>export</string>
	<key>manageAppVersionAndBuildNumber</key>
	<false/>
	<key>method</key>
	<string>app-store-connect</string>
	<key>signingStyle</key>
	<string>automatic</string>
	<key>teamID</key>
	<string>$teamId</string>
	<key>uploadSymbols</key>
	<true/>
</dict>
</plist>
''';

  /// Fails when a bundle of [ipa] lacks an entitlement that its target has.
  Future<void> _checkEntitlements(
    File ipa,
    Map<String, Map<String, Object?>> entitlements,
  ) async {
    final unzipped = Directory(p.join(_buildPath, 'ipa', 'unzipped'));
    if (unzipped.existsSync()) {
      unzipped.deleteSync(recursive: true);
    }
    await processRunner.capture('ditto', ['-x', '-k', ipa.path, unzipped.path]);
    final app = _single(Directory(p.join(unzipped.path, 'Payload')), '.app');
    for (final MapEntry(key: relativePath, value: expected)
        in entitlements.entries) {
      final bundlePath = p.join(app.path, relativePath);
      final signed = File(p.join(_buildPath, 'ipa', 'entitlements.plist'))
        ..writeAsStringSync(
          await processRunner.capture('codesign', [
            '--display',
            '--entitlements',
            '-',
            '--xml',
            bundlePath,
          ]),
        );
      final actual = await _readPlist(signed.path);
      final missing = expected.keys.where((key) => !actual.containsKey(key));
      if (missing.isNotEmpty) {
        throw ReleaseException(
          'The exported ${p.basename(bundlePath)} lacks the entitlements '
          '${missing.join(', ')}.',
        );
      }
      log(
        'The exported ${p.basename(bundlePath)} has the entitlements '
        '${actual.keys.join(', ')}.',
      );
    }
  }

  /// Uploads [ipa] with altool, which reads the API key from a
  /// `private_keys` folder in the folder that it runs in.
  Future<void> _upload(
    File ipa, {
    required String appId,
    required String bundleId,
    required String version,
    required String buildNumber,
  }) async {
    final keyDirectory = await Directory.systemTemp.createTemp('app_release');
    try {
      File(
          p.join(
            keyDirectory.path,
            'private_keys',
            'AuthKey_${credentials.keyId}.p8',
          ),
        )
        ..createSync(recursive: true)
        ..writeAsStringSync(
          File(credentials.privateKeyPath).readAsStringSync(),
        );
      log('Uploading the IPA to App Store Connect...');
      await processRunner.stream('xcrun', [
        'altool',
        '--upload-package',
        ipa.absolute.path,
        '--type',
        'ios',
        '--apple-id',
        appId,
        '--bundle-id',
        bundleId,
        '--bundle-version',
        buildNumber,
        '--bundle-short-version-string',
        version,
        '--apiKey',
        credentials.keyId,
        '--apiIssuer',
        credentials.issuerId,
      ], workingDirectory: keyDirectory.path);
    } finally {
      keyDirectory.deleteSync(recursive: true);
    }
  }

  Future<Map<String, Object?>> _readPlist(String path) async {
    final json = await processRunner.capture('plutil', [
      '-convert',
      'json',
      '-o',
      '-',
      path,
    ]);
    return jsonDecode(json) as Map<String, Object?>;
  }

  static Directory _single(Directory directory, String extension) {
    final found = directory.listSync().whereType<Directory>().where(
      (entity) => entity.path.endsWith(extension),
    );
    if (found.length != 1) {
      throw ReleaseException(
        '${directory.path} has ${found.length} $extension bundles, not one.',
      );
    }
    return found.single;
  }

  static File _singleFile(Directory directory, String extension) {
    final found = directory.listSync().whereType<File>().where(
      (entity) => entity.path.endsWith(extension),
    );
    if (found.length != 1) {
      throw ReleaseException(
        '${directory.path} has ${found.length} $extension files, not one.',
      );
    }
    return found.single;
  }
}

/// The build settings of one target, from `xcodebuild -showBuildSettings`.
final class _TargetSettings {
  const new(this._settings);

  final Map<String, String> _settings;

  static final _variable = RegExp(r'\$[({](\w+)[)}]');

  String get team {
    final team = _settings['DEVELOPMENT_TEAM'];
    if (team == null || team.isEmpty) {
      throw const ReleaseException('The app target has no team.');
    }
    return team;
  }

  String get projectDirectory => _settings['PROJECT_DIR']!;

  String? get entitlementsPath {
    final path = _settings['CODE_SIGN_ENTITLEMENTS'];
    return path == null || path.isEmpty ? null : path;
  }

  /// Replaces the build settings in [text], as Xcode does for the
  /// entitlements, such as `$(AppIdentifierPrefix)`.
  String expand(String text) => text.replaceAllMapped(_variable, (match) {
    final name = match[1]!;
    return switch (name) {
      'AppIdentifierPrefix' || 'TeamIdentifierPrefix' => '$team.',
      _ =>
        _settings[name] ??
            (throw ReleaseException(
              'The entitlements use $name, which is not a build setting.',
            )),
    };
  });
}
