import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:onepage/adapters/adapters.dart';
import 'package:onepage/pages/pages.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:provider_utils/provider_utils.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../utils/clients.dart';
import '../utils/fake_initialization.dart';

void main() {
  group('InitializationPage', () {
    testWidgets('shows a failed start and initializes again on retry', (
      tester,
    ) async {
      LocaleSettings.setLocaleRawSync('en');
      var failing = true;

      await tester.pumpWidget(
        ProviderScope(
          retry: noRetry,
          overrides: [
            prefsClientProvider.overrideWithValue(createPrefsClient()),
            notificationClientInitializingProvider.overrideWith(
              (ref) async => createNotificationClient(),
            ),
            initializationProvider.overrideWith(
              () => FakeInitialization(() async {
                if (failing) {
                  throw Exception('failed');
                }
              }),
            ),
            updateRequestMessageProvider.overrideWithValue(null),
          ],
          child: TranslationProvider(
            child: MaterialApp(
              localizationsDelegates: localizationsDelegates,
              supportedLocales: AppLocaleUtils.supportedLocales,
              locale: const Locale('en'),
              home: InitializationPage(onInitialized: (_) => null),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Could not start the app'), findsOneWidget);

      failing = false;
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Could not start the app'), findsNothing);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets(
      'opens the store page of the platform in its app on Update Now',
      (tester) async {
        LocaleSettings.setLocaleRawSync('en');
        final urlLauncher = _FakeUrlLauncher();
        UrlLauncherPlatform.instance = urlLauncher;

        await tester.pumpWidget(
          ProviderScope(
            retry: noRetry,
            overrides: [
              prefsClientProvider.overrideWithValue(createPrefsClient()),
              notificationClientInitializingProvider.overrideWith(
                (ref) async => createNotificationClient(),
              ),
              initializationProvider.overrideWith(
                () => FakeInitialization(() async {}),
              ),
              updateRequestMessageProvider.overrideWithValue('Update please'),
            ],
            child: TranslationProvider(
              child: MaterialApp(
                localizationsDelegates: localizationsDelegates,
                supportedLocales: AppLocaleUtils.supportedLocales,
                locale: const Locale('en'),
                home: InitializationPage(onInitialized: (_) => null),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Update Now'));
        await tester.pump();

        final expectedUrl = switch (defaultTargetPlatform) {
          TargetPlatform.android =>
            'https://play.google.com/store/apps/details?id=com.naipaka.onepage',
          _ =>
            'https://apps.apple.com/us/app/one-page-simple-diary/id6738889085',
        };
        expect(urlLauncher.launchedUrl, expectedUrl);
        expect(urlLauncher.mode, PreferredLaunchMode.externalApplication);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );
  });
}

class _FakeUrlLauncher extends UrlLauncherPlatform
    with MockPlatformInterfaceMixin {
  String? launchedUrl;
  PreferredLaunchMode? mode;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launchedUrl = url;
    mode = options.mode;
    return true;
  }
}
