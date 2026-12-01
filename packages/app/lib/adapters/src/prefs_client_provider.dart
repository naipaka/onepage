import 'package:notification_client/notification_client.dart';
import 'package:prefs_client/prefs_client.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'notification_client_provider.dart';

part 'prefs_client_provider.g.dart';

/// Initializes the shared preferences client once at startup.
@Riverpod(keepAlive: true)
Future<PrefsClient> prefsClientInitializing(Ref ref) =>
    PrefsClient.initialize();

/// Provider for the shared preferences client.
///
/// Throws until [prefsClientInitializingProvider] completes, which
/// `initializationProvider` waits for before the app shows any page.
@Riverpod(keepAlive: true)
PrefsClient prefsClient(Ref ref) {
  return ref.watch(prefsClientInitializingProvider).requireValue;
}

/// Provider for text input haptic feedback enabled state.
///
/// This provider manages the text input haptic feedback setting,
/// providing reactive updates when the preference changes.
@riverpod
class TextInputHapticEnabled extends _$TextInputHapticEnabled {
  PrefsClient get _prefsClient => ref.read(prefsClientProvider);

  @override
  bool build() {
    final prefsClient = ref.watch(prefsClientProvider);
    return prefsClient.textInputHapticEnabled;
  }

  /// Updates the text input haptic feedback enabled state.
  ///
  /// This method updates both the provider state and persists the change
  /// to SharedPreferences.
  Future<void> setEnabled({required bool enabled}) async {
    state = enabled;
    await _prefsClient.setTextInputHapticEnabled(enabled: enabled);
  }
}

/// Provider for other haptic feedback enabled state.
///
/// This provider manages the other haptic feedback setting (button taps,
/// toggles, navigation), providing reactive updates when the preference
/// changes.
@riverpod
class OtherHapticEnabled extends _$OtherHapticEnabled {
  PrefsClient get _prefsClient => ref.read(prefsClientProvider);

  @override
  bool build() {
    final prefsClient = ref.watch(prefsClientProvider);
    return prefsClient.otherHapticEnabled;
  }

  /// Updates the other haptic feedback enabled state.
  ///
  /// This method updates both the provider state and persists the change
  /// to SharedPreferences.
  Future<void> setEnabled({required bool enabled}) async {
    state = enabled;
    await _prefsClient.setOtherHapticEnabled(enabled: enabled);
  }
}

/// Provider for whether the user declined to recover the remaining photos.
@Riverpod(keepAlive: true)
class PhotoRecoveryDismissed extends _$PhotoRecoveryDismissed {
  PrefsClient get _prefsClient => ref.read(prefsClientProvider);

  @override
  bool build() {
    final prefsClient = ref.watch(prefsClientProvider);
    return prefsClient.photoRecoveryDismissed;
  }

  /// Stops reminding the user about the remaining photos.
  Future<void> dismiss() async {
    state = true;
    await _prefsClient.setPhotoRecoveryDismissed(dismissed: true);
  }
}

/// {@template onepage.RecentDiarySearchTerms}
/// The diary search terms that the user used recently, the newest first.
///
/// A term counts as used when the user opens one of its results or submits
/// it from the keyboard. Terms that differ only in letter case are the same
/// term, since the search ignores letter case.
/// {@endtemplate}
@Riverpod(keepAlive: true)
class RecentDiarySearchTerms extends _$RecentDiarySearchTerms {
  /// The most terms to keep.
  static const maxCount = 5;

  PrefsClient get _prefsClient => ref.read(prefsClientProvider);

  @override
  List<String> build() {
    final prefsClient = ref.watch(prefsClientProvider);
    return prefsClient.recentDiarySearchTerms;
  }

  /// Puts [term] first, removing the same term used before.
  Future<void> add(String term) {
    final key = term.toLowerCase();
    final otherTerms = state.where((t) => t.toLowerCase() != key);
    final recentTerms = [term, ...otherTerms].take(maxCount).toList();
    return _save(recentTerms);
  }

  /// Removes [term].
  Future<void> remove(String term) {
    return _save(state.where((t) => t != term).toList());
  }

  /// Removes every term.
  Future<void> clear() => _save([]);

  Future<void> _save(List<String> terms) async {
    state = terms;
    await _prefsClient.setRecentDiarySearchTerms(terms);
  }
}

/// {@template onepage.NotificationSettingsNotifier}
/// Notifier for managing notification settings.
/// {@endtemplate}
@Riverpod(keepAlive: true)
class NotificationSettings extends _$NotificationSettings {
  PrefsClient get _prefsClient => ref.read(prefsClientProvider);

  NotificationClient get _notificationClient =>
      ref.read(notificationClientProvider);

  @override
  List<NotificationSetting> build() {
    final prefsClient = ref.watch(prefsClientProvider);
    final jsonList = prefsClient.notificationSettings;
    final settings = jsonList.map(NotificationSetting.fromJson).toList();

    // If no settings exist, create default settings
    if (settings.isEmpty) {
      const defaultSettings = [
        NotificationSetting(id: 1, hour: 8, isEnabled: false),
        NotificationSetting(id: 2, hour: 12, isEnabled: false),
        NotificationSetting(id: 3, hour: 20, isEnabled: false),
      ];
      return defaultSettings;
    }

    return settings;
  }

  /// Add a new notification time.
  Future<void> addNotificationTime(int hour) async {
    final currentSettings = state;

    // Prevent adding more than 3 notifications
    if (currentSettings.length >= 3) {
      return;
    }

    // Generate new ID
    final newId = currentSettings.isEmpty
        ? 1
        : currentSettings.map((s) => s.id).reduce((a, b) => a > b ? a : b) + 1;

    final newSetting = NotificationSetting(
      id: newId,
      hour: hour,
      isEnabled: false,
    );

    final updatedSettings = [...currentSettings, newSetting];
    await _saveSettings(updatedSettings);
    state = updatedSettings;
  }

  /// Update an existing notification time.
  Future<void> updateNotificationTime(int id, int hour) async {
    final currentSettings = state;
    final updatedSettings = currentSettings.map((setting) {
      if (setting.id == id) {
        return setting.copyWith(hour: hour);
      }
      return setting;
    }).toList();
    await _saveSettings(updatedSettings);
    state = updatedSettings;
  }

  /// Remove a notification setting.
  Future<void> removeNotificationTime(int id) async {
    final currentSettings = state;

    // Prevent removing the last setting
    if (currentSettings.length <= 1) {
      return;
    }

    final updatedSettings = currentSettings.where((s) => s.id != id).toList();
    await _saveSettings(updatedSettings);
    state = updatedSettings;
  }

  /// Toggle notification enabled/disabled.
  ///
  /// Asks for the permission to send notifications before enabling one.
  /// Returns false, leaving the setting as it is, when the user denies it.
  Future<bool> toggleNotification(int id) async {
    final currentSettings = state;
    final enabling = currentSettings.any(
      (setting) => setting.id == id && !setting.isEnabled,
    );
    if (enabling && !await _notificationClient.requestPermissions()) {
      return false;
    }

    final updatedSettings = currentSettings.map((setting) {
      if (setting.id == id) {
        return setting.copyWith(isEnabled: !setting.isEnabled);
      }
      return setting;
    }).toList();

    await _saveSettings(updatedSettings);
    state = updatedSettings;
    return true;
  }

  /// Save settings to preferences.
  Future<void> _saveSettings(List<NotificationSetting> settings) async {
    final jsonList = settings.map((setting) => setting.toJson()).toList();
    await _prefsClient.setNotificationSettings(jsonList);
  }
}
