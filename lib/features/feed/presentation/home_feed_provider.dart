/// Part P-061 scope: `homeFeedProvider` â€” the single source of truth
/// for "what does the Home Feed look like right now," including
/// pagination position. Plain, non-code-gen Riverpod (`AsyncNotifier`),
/// same convention as `OwnProductsNotifier`/`ModerationQueueNotifier`.
///
/// ### Why a custom `FeedState`, not `AsyncNotifier<List<FeedItem>>`
///
/// Unlike `ownContentProvider`/`moderationQueueProvider` (a bare list is
/// the whole state), the Home Feed genuinely needs a few more pieces of
/// state the screen must react to: [FeedState.nextCursor] (so
/// `loadMore()` knows what to send, and so the screen can stop calling
/// it once it's `null`), [FeedState.isLoadingMore] (so the screen can
/// show a bottom-of-list spinner distinct from the initial full-screen
/// `LoadingIndicator`, which only applies to `AsyncLoading` as a
/// whole) and [FeedState.loadMoreFailed] (so a failed next page shows
/// a Retry row instead of retrying by itself). `FeedState` lives here
/// in `presentation/`, not
/// `domain/`, because it is UI-pagination bookkeeping, not a Home-Feed
/// business concept the backend has any notion of.
///
/// ### `refresh()` vs `loadMore()` â€” two different resets
///
/// * [refresh] discards ALL local state (items AND cursor) and calls
///   `fetchHomeFeed(cursor: null)` â€” a genuine fresh first page, per
///   P-061's own spec ("bypassing any locally-cached list state,
///   always hitting the real first-page endpoint"). Uses
///   [AsyncValue.guard], exactly like `OwnContentNotifier.refresh()`
///   (Part P-044) â€” a failed refresh settles into [AsyncError] without
///   rethrowing, since it's a non-destructive, retryable read.
/// * [loadMore] APPENDS to the existing list using the current
///   `nextCursor`. A no-op (returns immediately) if `nextCursor` is
///   `null` (nothing more to fetch), if a load is already in flight,
///   or while the previous attempt is still marked failed (the
///   user's Retry clears that), the same "ignore a duplicate call
///   while one is running" guard `ModerationQueueNotifier._inFlight`
///   uses for approve/reject, applied here to a scroll-triggered call
///   instead of a tap.
///
/// ### Failure contract
///
/// [loadMore]'s failure does NOT clear the already-loaded items: it
/// sets [FeedState.loadMoreFailed] and rethrows, and the screen
/// catches that (a scroll listener has nothing useful to do with an
/// error) and shows a Retry row at the bottom of the list.
/// `isLoadingMore` goes back to `false`, and nothing retries on its
/// own until the user taps Retry, so a dead connection cannot turn
/// into a request loop.
///
/// ### Wrap-around (never-dry feed)
///
/// The backend wraps around when a user reaches the end, so a later
/// page can repeat content that is already on screen. [loadMore]
/// keeps only items whose (contentType, id) pair is not loaded yet; a
/// page that adds nothing new means a whole cycle has been shown, so
/// `nextCursor` is cleared and the list stops there instead of
/// growing forever with duplicates.
///
/// ### Why `autoDispose`, and why retry is disabled
///
/// Same reasoning as `moderationQueueProvider`: the Home Feed is live,
/// per-session content â€” leaving via a signed-out session or the
/// screen going away should not keep a stale feed cached in memory.
/// Riverpod 3.x's automatic exponential-backoff retry is disabled
/// (`retry: (retryCount, error) => null`) â€” this screen shows its own
/// Retry button; a hidden background retry would only delay the
/// visible error state, matching every other `autoDispose` provider in
/// this project.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/feed_repository.dart';
import '../domain/feed_item_entity.dart';

class FeedState {
  const FeedState({
    required this.items,
    required this.nextCursor,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
  });

  final List<FeedItem> items;
  final String? nextCursor;
  final bool isLoadingMore;

  /// The last attempt to load another page failed. While this is true
  /// the list shows a Retry row and [HomeFeedNotifier.loadMore] does
  /// not retry on its own; the user's Retry clears it.
  final bool loadMoreFailed;

  FeedState copyWith({
    List<FeedItem>? items,
    String? nextCursor,
    bool? isLoadingMore,
    bool? loadMoreFailed,
    bool clearNextCursor = false,
  }) {
    return FeedState(
      items: items ?? this.items,
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    );
  }
}

class HomeFeedNotifier extends AsyncNotifier<FeedState> {
  @override
  Future<FeedState> build() async {
    final page = await ref.watch(feedRepositoryProvider).fetchHomeFeed();
    return FeedState(items: page.items, nextCursor: page.nextCursor);
  }

  /// Discards local state and fetches a genuine fresh first page.
  Future<void> refresh() async {
    state = const AsyncValue<FeedState>.loading();
    state = await AsyncValue.guard<FeedState>(() async {
      final page = await ref.read(feedRepositoryProvider).fetchHomeFeed();
      return FeedState(items: page.items, nextCursor: page.nextCursor);
    });
  }

  /// Appends the next page using the current `nextCursor`. No-op if
  /// there is nothing more to fetch, a load is already in flight, or
  /// the previous attempt failed (the screen's Retry clears that).
  /// [retry] is true only for the user's Retry tap: it goes through even
  /// while the last attempt is marked failed (that is what clears the
  /// mark). Automatic loads from scrolling never pass it.
  Future<void> loadMore({bool retry = false}) async {
    final current = state.value;

    if (current == null ||
        current.nextCursor == null ||
        current.isLoadingMore ||
        (current.loadMoreFailed && !retry)) {
      return;
    }

    state = AsyncData(
      current.copyWith(isLoadingMore: true, loadMoreFailed: false),
    );

    try {
      final page = await ref
          .read(feedRepositoryProvider)
          .fetchHomeFeed(cursor: current.nextCursor);
      if (!ref.mounted) return;

      // The backend wraps around (FEED_WRAP_AROUND), so this page may
      // repeat items that are already on screen. Only new ones are
      // appended; a page that adds nothing means a whole cycle has
      // been shown, and the list stops instead of repeating forever.
      final seen = <String>{
        for (final item in current.items) _feedKey(item),
      };
      final fresh = <FeedItem>[];
      for (final item in page.items) {
        if (seen.add(_feedKey(item))) {
          fresh.add(item);
        }
      }

      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...fresh],
          nextCursor: page.nextCursor,
          isLoadingMore: false,
          loadMoreFailed: false,
          clearNextCursor: page.nextCursor == null || fresh.isEmpty,
        ),
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = AsyncData(
        current.copyWith(isLoadingMore: false, loadMoreFailed: true),
      );
      rethrow;
    }
  }

  /// Identity of one feed row, used to drop the repeats the backend's
  /// wrap-around serves once a user has scrolled a whole cycle.
  static String _feedKey(FeedItem item) => '${item.contentType}:${item.id}';
}

/// Exposes [HomeFeedNotifier] to the rest of the app. `autoDispose`
/// and retry-disabled on purpose â€” see the class docstring above.
final homeFeedProvider =
    AsyncNotifierProvider.autoDispose<HomeFeedNotifier, FeedState>(
      HomeFeedNotifier.new,
      retry: (retryCount, error) => null,
    );
