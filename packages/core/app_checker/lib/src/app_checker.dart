import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

import 'app_check_token_fetch_result.dart';

/// A wrapper for Firebase App Check that attests the app to Firebase.
class AppChecker {
  /// Creates an AppChecker that uses the default Firebase App Check and
  /// chooses the providers by whether this is a debug build.
  new() : this._(FirebaseAppCheck.instance, isDebugBuild: kDebugMode);

  /// Creates an AppChecker for testing with a custom FirebaseAppCheck.
  @visibleForTesting
  new forTesting(
    FirebaseAppCheck appCheck, {
    required bool isDebugBuild,
  }) : this._(appCheck, isDebugBuild: isDebugBuild);

  new _(this._appCheck, {required this._isDebugBuild});

  final FirebaseAppCheck _appCheck;
  final bool _isDebugBuild;

  /// Activates App Check. Call it right after `Firebase.initializeApp`.
  ///
  /// Debug builds use the debug providers, which send a debug token that is
  /// registered in the Firebase console. Other builds use App Attest, falling
  /// back to DeviceCheck where App Attest is not supported, on Apple
  /// platforms, and Play Integrity on Android.
  Future<void> activate() async {
    await _appCheck.activate(
      providerApple: _isDebugBuild
          ? const AppleDebugProvider()
          : const AppleAppAttestWithDeviceCheckFallbackProvider(),
      providerAndroid: _isDebugBuild
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
    );
  }

  /// Fetches an App Check token and returns whether it succeeded and how long
  /// it took.
  ///
  /// A valid token already on the device is returned without attesting again.
  Future<AppCheckTokenFetchResult> fetchToken() async {
    final stopwatch = Stopwatch()..start();
    try {
      await _appCheck.getToken();
      return AppCheckTokenFetchSucceeded(elapsed: stopwatch.elapsed);
    } on Exception catch (error, stackTrace) {
      return AppCheckTokenFetchFailed(
        elapsed: stopwatch.elapsed,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
