// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: duplicate_ignore, type=lint, implicit_dynamic_parameter, implicit_dynamic_type, implicit_dynamic_method, strict_raw_type

part of 'diary_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// A provider that creates a [DiaryCommand] instance.
///
/// {@macro diary.DiaryCommand}

@ProviderFor(diaryCommand)
final diaryCommandProvider = DiaryCommandProvider._();

/// A provider that creates a [DiaryCommand] instance.
///
/// {@macro diary.DiaryCommand}

final class DiaryCommandProvider
    extends $FunctionalProvider<DiaryCommand, DiaryCommand, DiaryCommand>
    with $Provider<DiaryCommand> {
  /// A provider that creates a [DiaryCommand] instance.
  ///
  /// {@macro diary.DiaryCommand}
  DiaryCommandProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'diaryCommandProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$diaryCommandHash();

  @$internal
  @override
  $ProviderElement<DiaryCommand> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DiaryCommand create(Ref ref) {
    return diaryCommand(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DiaryCommand value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DiaryCommand>(value),
    );
  }
}

String _$diaryCommandHash() => r'ffb780d76c5eff004a8f280f5a8290afb6d36d89';

/// A provider that creates a [DiaryQuery] instance.
///
/// {@macro diary.DiaryQuery}

@ProviderFor(diaryQuery)
final diaryQueryProvider = DiaryQueryProvider._();

/// A provider that creates a [DiaryQuery] instance.
///
/// {@macro diary.DiaryQuery}

final class DiaryQueryProvider
    extends $FunctionalProvider<DiaryQuery, DiaryQuery, DiaryQuery>
    with $Provider<DiaryQuery> {
  /// A provider that creates a [DiaryQuery] instance.
  ///
  /// {@macro diary.DiaryQuery}
  DiaryQueryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'diaryQueryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$diaryQueryHash();

  @$internal
  @override
  $ProviderElement<DiaryQuery> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DiaryQuery create(Ref ref) {
    return diaryQuery(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DiaryQuery value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DiaryQuery>(value),
    );
  }
}

String _$diaryQueryHash() => r'c2aaf09175f18fb5ff5d9eefca6e772125fae621';

/// Provides the diary images whose photo data is outside the app.
///
/// This is not a stream, because a paused stream keeps the database from
/// closing during a restore.

@ProviderFor(externalDiaryImages)
final externalDiaryImagesProvider = ExternalDiaryImagesProvider._();

/// Provides the diary images whose photo data is outside the app.
///
/// This is not a stream, because a paused stream keeps the database from
/// closing during a restore.

final class ExternalDiaryImagesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DiaryImage>>,
          List<DiaryImage>,
          FutureOr<List<DiaryImage>>
        >
    with $FutureModifier<List<DiaryImage>>, $FutureProvider<List<DiaryImage>> {
  /// Provides the diary images whose photo data is outside the app.
  ///
  /// This is not a stream, because a paused stream keeps the database from
  /// closing during a restore.
  ExternalDiaryImagesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'externalDiaryImagesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$externalDiaryImagesHash();

  @$internal
  @override
  $FutureProviderElement<List<DiaryImage>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<DiaryImage>> create(Ref ref) {
    return externalDiaryImages(ref);
  }
}

String _$externalDiaryImagesHash() =>
    r'8912ee620dacb476e93e549f87a44425ffb955b5';

/// Provides a list of diaries within the specified date range.

@ProviderFor(diaries)
final diariesProvider = DiariesFamily._();

/// Provides a list of diaries within the specified date range.

final class DiariesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Diary>>,
          List<Diary>,
          FutureOr<List<Diary>>
        >
    with $FutureModifier<List<Diary>>, $FutureProvider<List<Diary>> {
  /// Provides a list of diaries within the specified date range.
  DiariesProvider._({
    required DiariesFamily super.from,
    required ({DateTime fromDate, DateTime toDate}) super.argument,
  }) : super(
         retry: null,
         name: r'diariesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$diariesHash();

  @override
  String toString() {
    return r'diariesProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<List<Diary>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Diary>> create(Ref ref) {
    final argument = this.argument as ({DateTime fromDate, DateTime toDate});
    return diaries(ref, fromDate: argument.fromDate, toDate: argument.toDate);
  }

  @override
  bool operator ==(Object other) {
    return other is DiariesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$diariesHash() => r'e347de2da1cfd27fbb40270f984fd339032c3b6d';

/// Provides a list of diaries within the specified date range.

final class DiariesFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<Diary>>,
          ({DateTime fromDate, DateTime toDate})
        > {
  DiariesFamily._()
    : super(
        retry: null,
        name: r'diariesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Provides a list of diaries within the specified date range.

  DiariesProvider call({
    required DateTime fromDate,
    required DateTime toDate,
  }) => DiariesProvider._(
    argument: (fromDate: fromDate, toDate: toDate),
    from: this,
  );

  @override
  String toString() => r'diariesProvider';
}

/// Provides a list of diaries with dates within the specified date range.

@ProviderFor(CachedDiaries)
final cachedDiariesProvider = CachedDiariesProvider._();

/// Provides a list of diaries with dates within the specified date range.
final class CachedDiariesProvider
    extends $AsyncNotifierProvider<CachedDiaries, DiariesWithDates> {
  /// Provides a list of diaries with dates within the specified date range.
  CachedDiariesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cachedDiariesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cachedDiariesHash();

  @$internal
  @override
  CachedDiaries create() => CachedDiaries();
}

String _$cachedDiariesHash() => r'1247f671e1687ecadb53a3050206939ce9171065';

/// Provides a list of diaries with dates within the specified date range.

abstract class _$CachedDiaries extends $AsyncNotifier<DiariesWithDates> {
  FutureOr<DiariesWithDates> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<DiariesWithDates>, DiariesWithDates>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DiariesWithDates>, DiariesWithDates>,
              AsyncValue<DiariesWithDates>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The term typed to search the diaries, kept to show it again when the
/// search is opened again.

@ProviderFor(DiarySearchTerm)
final diarySearchTermProvider = DiarySearchTermProvider._();

/// The term typed to search the diaries, kept to show it again when the
/// search is opened again.
final class DiarySearchTermProvider
    extends $NotifierProvider<DiarySearchTerm, String> {
  /// The term typed to search the diaries, kept to show it again when the
  /// search is opened again.
  DiarySearchTermProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'diarySearchTermProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$diarySearchTermHash();

  @$internal
  @override
  DiarySearchTerm create() => DiarySearchTerm();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$diarySearchTermHash() => r'7923b128f678e855b1cc63bd51f4a77f5941cd6d';

/// The term typed to search the diaries, kept to show it again when the
/// search is opened again.

abstract class _$DiarySearchTerm extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Provides the search results of [diarySearchTermProvider], from the newest
/// diary.
///
/// Searches after the term stops changing for a second, and has no results
/// for a term shorter than 2 characters. Loads the next pages with
/// [loadMore], and follows the changes made to the diaries of
/// [cachedDiariesProvider].

@ProviderFor(DiarySearch)
final diarySearchProvider = DiarySearchProvider._();

/// Provides the search results of [diarySearchTermProvider], from the newest
/// diary.
///
/// Searches after the term stops changing for a second, and has no results
/// for a term shorter than 2 characters. Loads the next pages with
/// [loadMore], and follows the changes made to the diaries of
/// [cachedDiariesProvider].
final class DiarySearchProvider
    extends $AsyncNotifierProvider<DiarySearch, SearchResult> {
  /// Provides the search results of [diarySearchTermProvider], from the newest
  /// diary.
  ///
  /// Searches after the term stops changing for a second, and has no results
  /// for a term shorter than 2 characters. Loads the next pages with
  /// [loadMore], and follows the changes made to the diaries of
  /// [cachedDiariesProvider].
  DiarySearchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'diarySearchProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$diarySearchHash();

  @$internal
  @override
  DiarySearch create() => DiarySearch();
}

String _$diarySearchHash() => r'b955384a658dc0b4d4b4d3751ff368daee3ab1a9';

/// Provides the search results of [diarySearchTermProvider], from the newest
/// diary.
///
/// Searches after the term stops changing for a second, and has no results
/// for a term shorter than 2 characters. Loads the next pages with
/// [loadMore], and follows the changes made to the diaries of
/// [cachedDiariesProvider].

abstract class _$DiarySearch extends $AsyncNotifier<SearchResult> {
  FutureOr<SearchResult> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<SearchResult>, SearchResult>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SearchResult>, SearchResult>,
              AsyncValue<SearchResult>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
