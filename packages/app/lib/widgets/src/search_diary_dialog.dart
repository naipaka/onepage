import 'dart:async';

import 'package:db_client/db_client.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:theme/theme.dart';
import 'package:widgets/widgets.dart';

import '../../adapters/adapters.dart';
import 'haptic_button.dart';

/// {@template onepage.SearchDiaryDialog}
/// Search dialog for diary entries.
/// {@endtemplate}
class SearchDiaryDialog extends HookConsumerWidget {
  /// {@macro onepage.SearchDiaryDialog}
  const new({super.key});

  /// Shows a search dialog for diary entries and returns the selected date.
  static Future<DateTime?> show(BuildContext context) async {
    return showDialog<DateTime?>(
      context: context,
      builder: (context) => const SearchDiaryDialog(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diarySearchTerm = ref.watch(diarySearchTermProvider);
    final diarySearchTermNotifier = ref.watch(
      diarySearchTermProvider.notifier,
    );

    final searchController = useTextEditingController(text: diarySearchTerm);
    final hasText = useListenableSelector(
      searchController,
      () => searchController.text.trim().isNotEmpty,
    );
    final searchFocusNode = useFocusNode();

    useEffect(() {
      searchFocusNode.requestFocus();
      return null;
    }, []);

    void searchRecentTerm(String term) {
      searchController.value = TextEditingValue(
        text: term,
        selection: TextSelection.collapsed(offset: term.length),
      );
      diarySearchTermNotifier.set(term);
    }

    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SearchBar(
              controller: searchController,
              focusNode: searchFocusNode,
              onChanged: diarySearchTermNotifier.set,
            ),
            const Gap(16),
            Flexible(
              child: switch (hasText) {
                true => const _SearchResultsView(),
                false => _RecentSearchTermsView(onSelected: searchRecentTerm),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends HookConsumerWidget {
  const new({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final void Function(String) onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSearching = ref.watch(
      diarySearchProvider.select((search) => search.isLoading),
    );
    final hasText = useListenableSelector(
      controller,
      () => controller.text.isNotEmpty,
    );

    final colorScheme = context.colorScheme;

    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: colorScheme.onSurface.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const SizedBox(width: 8),
          Icon(
            Icons.search,
            color: colorScheme.onSurface.withValues(alpha: 0.6),
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              decoration: InputDecoration(
                hintText: context.t.search.searchHint,
                hintStyle: TextStyle(
                  color: colorScheme.onSurface.withValues(alpha: 0.6),
                  fontSize: 17,
                  fontWeight: FontWeight.w400,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              textInputAction: TextInputAction.search,
              onChanged: onChanged,
            ),
          ),
          if (isSearching) ...[
            const SizedBox(width: 8),
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(width: 8),
          ] else if (hasText) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                controller.clear();
                onChanged('');
              },
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: colorScheme.onSurface.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.clear, color: colorScheme.surface, size: 14),
              ),
            ),
            const SizedBox(width: 8),
          ] else
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _SearchResultsView extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diarySearch = ref.watch(diarySearchProvider);

    // While a new term is searched for, the value is the result of the
    // previous term.
    return switch (diarySearch.value) {
      _ when diarySearch is AsyncError => const Padding(
        padding: EdgeInsets.all(16),
        child: _SearchFailedView(),
      ),
      null || SearchResult(searchTerm: '') => const _SearchPlaceholder(),
      SearchResult(diaries: []) => const Padding(
        padding: EdgeInsets.all(16),
        child: _NoSearchResultsView(),
      ),
      final result => _SearchResultListView(
        // A new term shows its results from the top.
        key: ValueKey(result.searchTerm),
        result: result,
      ),
    };
  }
}

class _SearchPlaceholder extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.search,
          size: 64,
          color: context.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
        ),
        const SizedBox(height: 16),
        BodyLargeText(
          context.t.search.placeholder,
          color: context.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
        ),
      ],
    );
  }
}

class _RecentSearchTermsView extends ConsumerWidget {
  const new({required this.onSelected});

  final void Function(String term) onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentDiarySearchTerms = ref.watch(recentDiarySearchTermsProvider);
    final recentDiarySearchTermsNotifier = ref.watch(
      recentDiarySearchTermsProvider.notifier,
    );

    final t = context.t.search;
    final colorScheme = context.colorScheme;

    if (recentDiarySearchTerms.isEmpty) {
      return const _SearchPlaceholder();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TitleSmallText(
                t.recentTitle,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            HapticTextButton(
              onPressed: recentDiarySearchTermsNotifier.clear,
              child: Text(t.clearRecent),
            ),
          ],
        ),
        Flexible(
          child: CustomScrollView(
            shrinkWrap: true,
            slivers: [
              SliverList.builder(
                itemCount: recentDiarySearchTerms.length,
                itemBuilder: (context, index) {
                  final term = recentDiarySearchTerms[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.history,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    title: BodyLargeText(term, maxLines: 1),
                    trailing: IconButton(
                      tooltip: t.removeRecent,
                      onPressed: () =>
                          recentDiarySearchTermsNotifier.remove(term),
                      icon: Icon(
                        Icons.close,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    onTap: () => onSelected(term),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NoSearchResultsView extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return BodyLargeText(
      context.t.search.noResults,
      color: context.colorScheme.onSurfaceVariant,
    );
  }
}

class _SearchFailedView extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diarySearchNotifier = ref.watch(diarySearchProvider.notifier);

    final t = context.t.search;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        BodyLargeText(
          t.failed,
          color: context.colorScheme.onSurfaceVariant,
          textAlign: TextAlign.center,
        ),
        const Gap(16),
        HapticTextButton(
          onPressed: diarySearchNotifier.retry,
          child: Text(t.retry),
        ),
      ],
    );
  }
}

class _SearchResultListView extends HookConsumerWidget {
  const new({required this.result, super.key});

  final SearchResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracker = ref.watch(trackerProvider);
    final diarySearchNotifier = ref.watch(diarySearchProvider.notifier);
    final recentDiarySearchTermsNotifier = ref.watch(
      recentDiarySearchTermsProvider.notifier,
    );
    final loadMoreFailed = useState(false);

    Future<void> loadMore() async {
      loadMoreFailed.value = false;
      try {
        await diarySearchNotifier.loadMore();
      } on Object catch (e, stackTrace) {
        unawaited(tracker.recordError(e, stackTrace));
        if (context.mounted) {
          loadMoreFailed.value = true;
        }
      }
    }

    return ScrollEndReachedListener(
      onEndReached: result.hasMore && !loadMoreFailed.value ? loadMore : null,
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: result.diaries.length + (result.hasMore ? 1 : 0),
        separatorBuilder: (context, index) => const Gap(8),
        itemBuilder: (context, index) {
          if (index == result.diaries.length) {
            return switch (loadMoreFailed.value) {
              true => _LoadMoreFailedItem(onRetry: loadMore),
              false => const _LoadingMoreItem(),
            };
          }

          final diary = result.diaries[index];
          return _SearchResultTile(
            diary: diary,
            searchTerm: result.searchTerm,
            onTap: () async {
              await recentDiarySearchTermsNotifier.add(result.searchTerm);
              if (context.mounted) {
                Navigator.of(context).pop(diary.date);
              }
            },
          );
        },
      ),
    );
  }
}

class _LoadMoreFailedItem extends StatelessWidget {
  const new({required this.onRetry});

  final void Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t.search;
    return Column(
      children: [
        BodyMediumText(
          t.loadMoreFailed,
          color: context.colorScheme.onSurfaceVariant,
          textAlign: TextAlign.center,
        ),
        const Gap(8),
        HapticTextButton(onPressed: onRetry, child: Text(t.retry)),
      ],
    );
  }
}

class _LoadingMoreItem extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: context.colorScheme.primary,
      ),
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  const new({
    required this.diary,
    required this.searchTerm,
    required this.onTap,
  });

  final DiaryEntry diary;
  final String searchTerm;
  final void Function() onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.2)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LabelMediumText(
                DateFormat.yMd(context.locale.languageCode).format(diary.date),
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              _HighlightedText(text: diary.content, searchTerm: searchTerm),
            ],
          ),
        ),
      ),
    );
  }
}

class _HighlightedText extends StatelessWidget {
  const new({required this.text, required this.searchTerm});

  final String text;
  final String searchTerm;

  @override
  Widget build(BuildContext context) {
    if (searchTerm.isEmpty) {
      return BodyMediumText(text);
    }

    final colorScheme = context.colorScheme;
    // Replace newlines with spaces to make search targets more visible.
    final normalizedText = text
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    final lowerText = normalizedText.toLowerCase();
    final lowerSearchTerm = searchTerm.toLowerCase();

    // Find the first occurrence position of the search term.
    final searchIndex = lowerText.indexOf(lowerSearchTerm);
    if (searchIndex == -1) {
      return BodyMediumText(normalizedText);
    }

    // Extract display text.
    // Total 60 characters regardless of search word length.
    const totalDisplayLength = 60;
    const halfLength = totalDisplayLength ~/ 2;
    // Simple calculation to ensure the search term is centered.
    final startIndex = (searchIndex - halfLength).clamp(
      0,
      normalizedText.length,
    );
    final endIndex = (startIndex + totalDisplayLength).clamp(
      0,
      normalizedText.length,
    );
    final displayText = normalizedText.substring(startIndex, endIndex);

    // Add ellipsis.
    final prefix = startIndex > 0 ? '...' : '';
    final suffix = endIndex < normalizedText.length ? '...' : '';

    // Create spans for highlighting.
    final spans = <TextSpan>[];

    // Add prefix.
    if (prefix.isNotEmpty) {
      spans.add(TextSpan(text: prefix));
    }

    // Search and highlight all matches within displayText.
    final lowerDisplayText = displayText.toLowerCase();
    var currentIndex = 0;

    var matchIndex = lowerDisplayText.indexOf(lowerSearchTerm);
    while (matchIndex != -1) {
      // Text before match.
      if (matchIndex > currentIndex) {
        spans.add(
          TextSpan(text: displayText.substring(currentIndex, matchIndex)),
        );
      }

      // Highlighted text.
      final actualMatch = displayText.substring(
        matchIndex,
        matchIndex + lowerSearchTerm.length,
      );
      spans.add(
        TextSpan(
          text: actualMatch,
          style: TextStyle(
            backgroundColor: colorScheme.primaryContainer,
            color: colorScheme.onPrimaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

      currentIndex = matchIndex + lowerSearchTerm.length;
      matchIndex = lowerDisplayText.indexOf(lowerSearchTerm, currentIndex);
    }

    // Remaining text.
    if (currentIndex < displayText.length) {
      spans.add(TextSpan(text: displayText.substring(currentIndex)));
    }

    // Add suffix.
    if (suffix.isNotEmpty) {
      spans.add(TextSpan(text: suffix));
    }

    return RichText(
      text: TextSpan(
        children: spans,
        style: context.textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
    );
  }
}
