import 'dart:async';

import 'package:clock/clock.dart';
import 'package:db_client/db_client.dart';
import 'package:diary/diary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:onepage/adapters/adapters.dart';
import 'package:provider_utils/provider_utils.dart';

import '../../utils/clients.dart';

/// A query whose pages after the first one fail to load.
class _FailingNextPageQuery extends DiaryQuery {
  new(DbClient dbClient) : super(dbClient: dbClient);

  @override
  Future<List<DiaryEntry>> searchDiaries({
    required String searchTerm,
    int? limit,
    int? offset,
  }) {
    if ((offset ?? 0) > 0) {
      return Future.error(Exception('failed'));
    }
    return super.searchDiaries(
      searchTerm: searchTerm,
      limit: limit,
      offset: offset,
    );
  }
}

/// A query whose searches fail while [fails] is true.
class _FailingQuery extends DiaryQuery {
  new(DbClient dbClient) : super(dbClient: dbClient);

  bool fails = true;

  @override
  Future<List<DiaryEntry>> searchDiaries({
    required String searchTerm,
    int? limit,
    int? offset,
  }) {
    if (fails) {
      return Future.error(Exception('failed'));
    }
    return super.searchDiaries(
      searchTerm: searchTerm,
      limit: limit,
      offset: offset,
    );
  }
}

void main() {
  late DbClient dbClient;
  late ProviderContainer container;
  late DateTime today;

  ProviderContainer createContainer({DiaryQuery? diaryQuery}) {
    final container = ProviderContainer(
      retry: noRetry,
      overrides: [
        dbClientProvider.overrideWithValue(dbClient),
        if (diaryQuery != null)
          diaryQueryProvider.overrideWithValue(diaryQuery),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() async {
    dbClient = createDbClient();
    final now = clock.now();
    today = DateTime(now.year, now.month, now.day);
    // The diaries of the 45 days before today, newest first in the results.
    for (var i = 1; i <= 45; i++) {
      await dbClient.insertDiary(
        content: 'cafe $i',
        date: DateTime(today.year, today.month, today.day - i),
      );
    }
    container = createContainer();
  });

  group('DiarySearchTerm', () {
    test('keeps the term without its surrounding spaces', () {
      container.read(diarySearchTermProvider.notifier).set('  cafe  ');

      expect(container.read(diarySearchTermProvider), 'cafe');
    });
  });

  group('DiarySearch', () {
    /// Searches for [searchTerm], keeping the results alive as the dialog does.
    Future<SearchResult> search(String searchTerm) {
      final subscription = container.listen(diarySearchProvider, (_, _) {});
      addTearDown(subscription.close);
      container.read(diarySearchTermProvider.notifier).set(searchTerm);
      return container.read(diarySearchProvider.future);
    }

    DiarySearch notifier() => container.read(diarySearchProvider.notifier);

    SearchResult result() => container.read(diarySearchProvider).requireValue;

    List<String> contents() => [
      for (final diary in result().diaries) diary.content,
    ];

    /// Waits for the next results that are not loading.
    Future<SearchResult> nextResult() {
      final completer = Completer<SearchResult>();
      final subscription = container.listen(diarySearchProvider, (_, next) {
        if (next case AsyncData(:final value) when !completer.isCompleted) {
          completer.complete(value);
        }
      });
      return completer.future.whenComplete(subscription.close);
    }

    test('has no results for an empty term', () async {
      final searched = await search('');

      expect(searched.diaries, isEmpty);
      expect(searched.hasMore, isFalse);
    });

    test('loadMore adds the next pages until none are left', () async {
      await search('cafe');

      await notifier().loadMore();
      await notifier().loadMore();

      expect(contents(), [for (var i = 1; i <= 45; i++) 'cafe $i']);
      expect(result().hasMore, isFalse);
    });

    test('calls during a load wait for it instead of loading again', () async {
      await search('cafe');

      await Future.wait([notifier().loadMore(), notifier().loadMore()]);

      expect(contents(), [for (var i = 1; i <= 40; i++) 'cafe $i']);
    });

    test('shows the results of the latest term only', () async {
      final subscription = container.listen(diarySearchProvider, (_, _) {});
      addTearDown(subscription.close);
      container.read(diarySearchTermProvider.notifier).set('cafe');
      final searched = await search('cafe 4');

      expect(searched.searchTerm, 'cafe 4');
      expect(
        searched.diaries.map((diary) => diary.content),
        everyElement(contains('cafe 4')),
      );
    });

    test(
      'throws a failed next page and keeps the loaded results',
      () async {
        container = createContainer(
          diaryQuery: _FailingNextPageQuery(dbClient),
        );
        await search('cafe');

        await expectLater(notifier().loadMore(), throwsException);

        final state = container.read(diarySearchProvider);
        expect(state.hasError, isFalse);
        expect(state.value?.diaries, hasLength(20));
      },
    );

    test('retry searches again after a failed search', () async {
      final diaryQuery = _FailingQuery(dbClient);
      container = createContainer(diaryQuery: diaryQuery);
      await expectLater(search('cafe'), throwsException);

      diaryQuery.fails = false;
      notifier().retry();

      final searched = await container.read(diarySearchProvider.future);
      expect(searched.diaries, hasLength(20));
    });

    group('follows the changes of the diaries', () {
      late CachedDiaries diaries;

      setUp(() async {
        final subscription = container.listen(cachedDiariesProvider, (_, _) {});
        addTearDown(subscription.close);
        await container.read(cachedDiariesProvider.future);
        diaries = container.read(cachedDiariesProvider.notifier);
        await search('cafe');
      });

      int idOf(String content) {
        return result().diaries.firstWhere((d) => d.content == content).id;
      }

      test('replaces an edited diary that still contains the term', () async {
        final changed = nextResult();
        await diaries.updateDiary(id: idOf('cafe 1'), content: 'cafe one');

        final searched = await changed;
        expect(searched.diaries.first.content, 'cafe one');
        expect(searched.diaries, hasLength(20));
      });

      test(
        'removes an edited diary that no longer contains the term',
        () async {
          final changed = nextResult();
          await diaries.updateDiary(id: idOf('cafe 1'), content: 'tea');

          final searched = await changed;
          expect(searched.diaries.first.content, 'cafe 2');
          expect(searched.diaries, hasLength(19));
        },
      );

      test('adds a new diary that contains the term', () async {
        final changed = nextResult();
        await diaries.addDiary(date: today, content: 'cafe today');

        final searched = await changed;
        expect(searched.diaries.first.content, 'cafe today');
        expect(searched.diaries, hasLength(21));
      });

      test('leaves out a diary older than the loaded results', () async {
        final older = await dbClient.searchDiaries(searchTerm: 'cafe 25');
        final changed = nextResult();
        await diaries.updateDiary(id: older.single.id, content: 'cafe old');
        // The change of the older diary leaves the results as they are, so
        // waits for the change of a loaded diary that follows it.
        await diaries.updateDiary(id: idOf('cafe 1'), content: 'cafe one');

        final searched = await changed;
        expect(
          searched.diaries.map((diary) => diary.content),
          isNot(contains('cafe old')),
        );
        expect(searched.diaries.first.content, 'cafe one');
        expect(searched.diaries, hasLength(20));
      });
    });
  });
}
