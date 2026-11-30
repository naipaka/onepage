import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:notification_client/notification_client.dart';
import 'package:onepage/adapters/adapters.dart';
import 'package:prefs_client/prefs_client.dart';
import 'package:provider_utils/provider_utils.dart';

import '../../utils/clients.dart';
import '../../utils/mock.dart';

void main() {
  group('PrefsClientProvider', () {
    late ProviderContainer container;
    late MockPrefsClient mockPrefsClient;
    late MockNotificationClient notificationClient;

    setUp(() {
      notificationClient = createNotificationClient();
      mockPrefsClient = MockPrefsClient();
      when(() => mockPrefsClient.textInputHapticEnabled).thenReturn(true);
      when(() => mockPrefsClient.otherHapticEnabled).thenReturn(false);
      when(() => mockPrefsClient.notificationSettings).thenReturn([]);
      when(
        () => mockPrefsClient.setTextInputHapticEnabled(
          enabled: any(named: 'enabled'),
        ),
      ).thenAnswer((_) async => true);
      when(
        () => mockPrefsClient.setOtherHapticEnabled(
          enabled: any(named: 'enabled'),
        ),
      ).thenAnswer((_) async => true);
      when(
        () => mockPrefsClient.setNotificationSettings(any()),
      ).thenAnswer((_) async => true);

      container = ProviderContainer(
        retry: noRetry,
        overrides: [
          prefsClientProvider.overrideWithValue(mockPrefsClient),
          notificationClientProvider.overrideWithValue(notificationClient),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('prefsClientProvider is not available before initialization', () {
      final container = ProviderContainer(
        retry: noRetry,
        overrides: [
          prefsClientInitializingProvider.overrideWith(
            (ref) => Completer<PrefsClient>().future,
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(() => container.read(prefsClientProvider), throwsA(anything));
    });

    test('prefsClientProvider provides the initialized client', () async {
      final container = ProviderContainer(
        retry: noRetry,
        overrides: [
          prefsClientInitializingProvider.overrideWith(
            (ref) async => mockPrefsClient,
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(prefsClientInitializingProvider.future);

      expect(container.read(prefsClientProvider), mockPrefsClient);
    });

    test('textInputHapticEnabledProvider returns initial state', () {
      final isEnabled = container.read(textInputHapticEnabledProvider);
      expect(isEnabled, isTrue);
      verify(() => mockPrefsClient.textInputHapticEnabled);
    });

    test('textInputHapticEnabledProvider can update state', () async {
      final notifier = container.read(textInputHapticEnabledProvider.notifier);

      await notifier.setEnabled(enabled: false);

      expect(container.read(textInputHapticEnabledProvider), isFalse);
      verify(() => mockPrefsClient.setTextInputHapticEnabled(enabled: false));
    });

    test('otherHapticEnabledProvider returns initial state', () {
      final isEnabled = container.read(otherHapticEnabledProvider);
      expect(isEnabled, isFalse);
      verify(() => mockPrefsClient.otherHapticEnabled);
    });

    test('otherHapticEnabledProvider can update state', () async {
      final notifier = container.read(otherHapticEnabledProvider.notifier);

      await notifier.setEnabled(enabled: true);

      expect(container.read(otherHapticEnabledProvider), isTrue);
      verify(() => mockPrefsClient.setOtherHapticEnabled(enabled: true));
    });

    test(
      'notificationSettingsProvider returns default settings when empty',
      () {
        final settings = container.read(notificationSettingsProvider);

        expect(settings.length, equals(3));
        expect(settings.every((s) => !s.isEnabled), isTrue);
        expect(settings.map((s) => s.hour), containsAll([8, 12, 20]));
      },
    );

    test('notificationSettingsProvider can add notification time', () async {
      final notifier = container.read(notificationSettingsProvider.notifier);

      final initialSettings = [
        const NotificationSetting(id: 1, hour: 8, isEnabled: false),
        const NotificationSetting(id: 2, hour: 12, isEnabled: false),
      ];

      when(() => mockPrefsClient.notificationSettings).thenReturn(
        initialSettings.map((s) => s.toJson()).toList(),
      );

      container.refresh(notificationSettingsProvider);

      await notifier.addNotificationTime(18);

      final settings = container.read(notificationSettingsProvider);
      expect(settings.length, equals(3));
      expect(settings.last.hour, equals(18));
    });

    test('notificationSettingsProvider can toggle notification', () async {
      final notifier = container.read(notificationSettingsProvider.notifier);

      final toggled = await notifier.toggleNotification(1);

      expect(toggled, isTrue);
      expect(
        container.read(notificationSettingsProvider).first.isEnabled,
        true,
      );
      verify(() => mockPrefsClient.setNotificationSettings(any()));
    });

    test(
      'notificationSettingsProvider keeps a notification off without the '
      'permission',
      () async {
        when(
          notificationClient.requestPermissions,
        ).thenAnswer((_) async => false);
        final notifier = container.read(notificationSettingsProvider.notifier);

        final toggled = await notifier.toggleNotification(1);

        expect(toggled, isFalse);
        expect(
          container.read(notificationSettingsProvider).first.isEnabled,
          false,
        );
        verifyNever(() => mockPrefsClient.setNotificationSettings(any()));
      },
    );
  });

  group('RecentDiarySearchTerms', () {
    late List<String> stored;
    late ProviderContainer container;

    setUp(() {
      stored = ['rain', 'cafe'];
      final prefsClient = MockPrefsClient();
      when(() => prefsClient.recentDiarySearchTerms).thenAnswer((_) => stored);
      when(() => prefsClient.setRecentDiarySearchTerms(any())).thenAnswer((
        invocation,
      ) async {
        stored = invocation.positionalArguments.single as List<String>;
        return true;
      });
      container = ProviderContainer(
        retry: noRetry,
        overrides: [prefsClientProvider.overrideWithValue(prefsClient)],
      );
      addTearDown(container.dispose);
    });

    RecentDiarySearchTerms notifier() =>
        container.read(recentDiarySearchTermsProvider.notifier);

    test('starts with the stored terms', () {
      expect(container.read(recentDiarySearchTermsProvider), ['rain', 'cafe']);
    });

    test('add puts the term first and stores the terms', () async {
      await notifier().add('tea');

      expect(container.read(recentDiarySearchTermsProvider), [
        'tea',
        'rain',
        'cafe',
      ]);
      expect(stored, ['tea', 'rain', 'cafe']);
    });

    test(
      'add moves a term used before to the first, ignoring letter case',
      () async {
        await notifier().add('Cafe');

        expect(container.read(recentDiarySearchTermsProvider), [
          'Cafe',
          'rain',
        ]);
      },
    );

    test('add keeps the newest terms up to the most', () async {
      for (var i = 0; i < RecentDiarySearchTerms.maxCount; i++) {
        await notifier().add('term $i');
      }

      final terms = container.read(recentDiarySearchTermsProvider);
      expect(terms, hasLength(RecentDiarySearchTerms.maxCount));
      expect(terms.first, 'term ${RecentDiarySearchTerms.maxCount - 1}');
      expect(terms, isNot(contains('cafe')));
    });

    test('remove removes the term', () async {
      await notifier().remove('rain');

      expect(container.read(recentDiarySearchTermsProvider), ['cafe']);
      expect(stored, ['cafe']);
    });

    test('clear removes every term', () async {
      await notifier().clear();

      expect(container.read(recentDiarySearchTermsProvider), isEmpty);
      expect(stored, isEmpty);
    });
  });
}
