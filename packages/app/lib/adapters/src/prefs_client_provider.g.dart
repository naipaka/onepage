// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: duplicate_ignore, type=lint, implicit_dynamic_parameter, implicit_dynamic_type, implicit_dynamic_method, strict_raw_type

part of 'prefs_client_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Initializes the shared preferences client once at startup.

@ProviderFor(prefsClientInitializing)
final prefsClientInitializingProvider = PrefsClientInitializingProvider._();

/// Initializes the shared preferences client once at startup.

final class PrefsClientInitializingProvider
    extends
        $FunctionalProvider<
          AsyncValue<PrefsClient>,
          PrefsClient,
          FutureOr<PrefsClient>
        >
    with $FutureModifier<PrefsClient>, $FutureProvider<PrefsClient> {
  /// Initializes the shared preferences client once at startup.
  PrefsClientInitializingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'prefsClientInitializingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$prefsClientInitializingHash();

  @$internal
  @override
  $FutureProviderElement<PrefsClient> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PrefsClient> create(Ref ref) {
    return prefsClientInitializing(ref);
  }
}

String _$prefsClientInitializingHash() =>
    r'62febdb5e5ee7ebeddc03cfd6222f84cc7670355';

/// Provider for the shared preferences client.
///
/// Throws until [prefsClientInitializingProvider] completes, which
/// `initializationProvider` waits for before the app shows any page.

@ProviderFor(prefsClient)
final prefsClientProvider = PrefsClientProvider._();

/// Provider for the shared preferences client.
///
/// Throws until [prefsClientInitializingProvider] completes, which
/// `initializationProvider` waits for before the app shows any page.

final class PrefsClientProvider
    extends $FunctionalProvider<PrefsClient, PrefsClient, PrefsClient>
    with $Provider<PrefsClient> {
  /// Provider for the shared preferences client.
  ///
  /// Throws until [prefsClientInitializingProvider] completes, which
  /// `initializationProvider` waits for before the app shows any page.
  PrefsClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'prefsClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$prefsClientHash();

  @$internal
  @override
  $ProviderElement<PrefsClient> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PrefsClient create(Ref ref) {
    return prefsClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PrefsClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PrefsClient>(value),
    );
  }
}

String _$prefsClientHash() => r'51d8c22763c005e56589fdce611f468d09599032';

/// Provider for text input haptic feedback enabled state.
///
/// This provider manages the text input haptic feedback setting,
/// providing reactive updates when the preference changes.

@ProviderFor(TextInputHapticEnabled)
final textInputHapticEnabledProvider = TextInputHapticEnabledProvider._();

/// Provider for text input haptic feedback enabled state.
///
/// This provider manages the text input haptic feedback setting,
/// providing reactive updates when the preference changes.
final class TextInputHapticEnabledProvider
    extends $NotifierProvider<TextInputHapticEnabled, bool> {
  /// Provider for text input haptic feedback enabled state.
  ///
  /// This provider manages the text input haptic feedback setting,
  /// providing reactive updates when the preference changes.
  TextInputHapticEnabledProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'textInputHapticEnabledProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$textInputHapticEnabledHash();

  @$internal
  @override
  TextInputHapticEnabled create() => TextInputHapticEnabled();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$textInputHapticEnabledHash() =>
    r'5792e13d5b1558e7c4e3e3001407873bdbbf04c1';

/// Provider for text input haptic feedback enabled state.
///
/// This provider manages the text input haptic feedback setting,
/// providing reactive updates when the preference changes.

abstract class _$TextInputHapticEnabled extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Provider for other haptic feedback enabled state.
///
/// This provider manages the other haptic feedback setting (button taps,
/// toggles, navigation), providing reactive updates when the preference
/// changes.

@ProviderFor(OtherHapticEnabled)
final otherHapticEnabledProvider = OtherHapticEnabledProvider._();

/// Provider for other haptic feedback enabled state.
///
/// This provider manages the other haptic feedback setting (button taps,
/// toggles, navigation), providing reactive updates when the preference
/// changes.
final class OtherHapticEnabledProvider
    extends $NotifierProvider<OtherHapticEnabled, bool> {
  /// Provider for other haptic feedback enabled state.
  ///
  /// This provider manages the other haptic feedback setting (button taps,
  /// toggles, navigation), providing reactive updates when the preference
  /// changes.
  OtherHapticEnabledProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'otherHapticEnabledProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$otherHapticEnabledHash();

  @$internal
  @override
  OtherHapticEnabled create() => OtherHapticEnabled();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$otherHapticEnabledHash() =>
    r'f773e4c2f86e63cf493e2ee0959f6249b5252061';

/// Provider for other haptic feedback enabled state.
///
/// This provider manages the other haptic feedback setting (button taps,
/// toggles, navigation), providing reactive updates when the preference
/// changes.

abstract class _$OtherHapticEnabled extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Provider for whether the user declined to recover the remaining photos.

@ProviderFor(PhotoRecoveryDismissed)
final photoRecoveryDismissedProvider = PhotoRecoveryDismissedProvider._();

/// Provider for whether the user declined to recover the remaining photos.
final class PhotoRecoveryDismissedProvider
    extends $NotifierProvider<PhotoRecoveryDismissed, bool> {
  /// Provider for whether the user declined to recover the remaining photos.
  PhotoRecoveryDismissedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'photoRecoveryDismissedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$photoRecoveryDismissedHash();

  @$internal
  @override
  PhotoRecoveryDismissed create() => PhotoRecoveryDismissed();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$photoRecoveryDismissedHash() =>
    r'78a6926dc8341fb481fd0e452ef962b12f566b06';

/// Provider for whether the user declined to recover the remaining photos.

abstract class _$PhotoRecoveryDismissed extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// {@template onepage.RecentDiarySearchTerms}
/// The diary search terms that the user used recently, the newest first.
///
/// A term counts as used when the user opens one of its results or submits
/// it from the keyboard. Terms that differ only in letter case are the same
/// term, since the search ignores letter case.
/// {@endtemplate}

@ProviderFor(RecentDiarySearchTerms)
final recentDiarySearchTermsProvider = RecentDiarySearchTermsProvider._();

/// {@template onepage.RecentDiarySearchTerms}
/// The diary search terms that the user used recently, the newest first.
///
/// A term counts as used when the user opens one of its results or submits
/// it from the keyboard. Terms that differ only in letter case are the same
/// term, since the search ignores letter case.
/// {@endtemplate}
final class RecentDiarySearchTermsProvider
    extends $NotifierProvider<RecentDiarySearchTerms, List<String>> {
  /// {@template onepage.RecentDiarySearchTerms}
  /// The diary search terms that the user used recently, the newest first.
  ///
  /// A term counts as used when the user opens one of its results or submits
  /// it from the keyboard. Terms that differ only in letter case are the same
  /// term, since the search ignores letter case.
  /// {@endtemplate}
  RecentDiarySearchTermsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentDiarySearchTermsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentDiarySearchTermsHash();

  @$internal
  @override
  RecentDiarySearchTerms create() => RecentDiarySearchTerms();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$recentDiarySearchTermsHash() =>
    r'8f316d7ccf0a1ce58f2455db69e4174639f3a64c';

/// {@template onepage.RecentDiarySearchTerms}
/// The diary search terms that the user used recently, the newest first.
///
/// A term counts as used when the user opens one of its results or submits
/// it from the keyboard. Terms that differ only in letter case are the same
/// term, since the search ignores letter case.
/// {@endtemplate}

abstract class _$RecentDiarySearchTerms extends $Notifier<List<String>> {
  List<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<String>, List<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<String>, List<String>>,
              List<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// {@template onepage.NotificationSettingsNotifier}
/// Notifier for managing notification settings.
/// {@endtemplate}

@ProviderFor(NotificationSettings)
final notificationSettingsProvider = NotificationSettingsProvider._();

/// {@template onepage.NotificationSettingsNotifier}
/// Notifier for managing notification settings.
/// {@endtemplate}
final class NotificationSettingsProvider
    extends $NotifierProvider<NotificationSettings, List<NotificationSetting>> {
  /// {@template onepage.NotificationSettingsNotifier}
  /// Notifier for managing notification settings.
  /// {@endtemplate}
  NotificationSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationSettingsHash();

  @$internal
  @override
  NotificationSettings create() => NotificationSettings();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<NotificationSetting> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<NotificationSetting>>(value),
    );
  }
}

String _$notificationSettingsHash() =>
    r'7f622d5a5b62093bf9cb999b8dee0a2c720e6674';

/// {@template onepage.NotificationSettingsNotifier}
/// Notifier for managing notification settings.
/// {@endtemplate}

abstract class _$NotificationSettings
    extends $Notifier<List<NotificationSetting>> {
  List<NotificationSetting> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<List<NotificationSetting>, List<NotificationSetting>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<NotificationSetting>, List<NotificationSetting>>,
              List<NotificationSetting>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
