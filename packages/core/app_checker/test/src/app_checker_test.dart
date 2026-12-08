import 'package:app_checker/app_checker.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../utils/mock.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(const AppleDebugProvider());
    registerFallbackValue(const AndroidDebugProvider());
  });

  group('constructor', () {
    test('Can create an instance', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      setupFirebaseCoreMocks();
      await Firebase.initializeApp();

      final target = AppChecker();

      expect(target, isA<AppChecker>());
    });
  });

  group('activate', () {
    Future<void> expectProviders({
      required bool isDebugBuild,
      required Matcher apple,
      required Matcher android,
    }) async {
      final appCheck = MockFirebaseAppCheck();
      when(
        () => appCheck.activate(
          providerApple: any(named: 'providerApple'),
          providerAndroid: any(named: 'providerAndroid'),
        ),
      ).thenAnswer((_) async {});
      final target = AppChecker.forTesting(
        appCheck,
        isDebugBuild: isDebugBuild,
      );

      await target.activate();

      verify(
        () => appCheck.activate(
          providerApple: any(named: 'providerApple', that: apple),
          providerAndroid: any(named: 'providerAndroid', that: android),
        ),
      ).called(1);
    }

    test('Uses the debug providers in a debug build', () async {
      await expectProviders(
        isDebugBuild: true,
        apple: isA<AppleDebugProvider>(),
        android: isA<AndroidDebugProvider>(),
      );
    });

    test(
      'Uses App Attest with DeviceCheck fallback and Play Integrity '
      'outside a debug build',
      () async {
        await expectProviders(
          isDebugBuild: false,
          apple: isA<AppleAppAttestWithDeviceCheckFallbackProvider>(),
          android: isA<AndroidPlayIntegrityProvider>(),
        );
      },
    );
  });

  group('fetchToken', () {
    test('Returns a succeeded result when a token is fetched', () async {
      final appCheck = MockFirebaseAppCheck();
      when(appCheck.getToken).thenAnswer((_) async => 'token');
      final target = AppChecker.forTesting(appCheck, isDebugBuild: false);

      final result = await target.fetchToken();

      expect(result, isA<AppCheckTokenFetchSucceeded>());
      expect(result.elapsed, greaterThanOrEqualTo(Duration.zero));
    });

    test(
      'Returns a failed result with the error when fetching throws',
      () async {
        final appCheck = MockFirebaseAppCheck();
        final error = FirebaseException(plugin: 'firebase_app_check');
        when(appCheck.getToken).thenThrow(error);
        final target = AppChecker.forTesting(appCheck, isDebugBuild: false);

        final result = await target.fetchToken();

        expect(result, isA<AppCheckTokenFetchFailed>());
        final failed = result as AppCheckTokenFetchFailed;
        expect(failed.error, error);
        expect(failed.stackTrace, isNotNull);
        expect(failed.elapsed, greaterThanOrEqualTo(Duration.zero));
      },
    );
  });
}
