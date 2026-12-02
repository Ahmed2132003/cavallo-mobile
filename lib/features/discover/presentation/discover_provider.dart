/// Part P-062 scope: `activeStoryGroupsProvider` and `discoverFeedProvider`
/// -- the two providers `DiscoverScreen` (a later step) is built on.
///
/// ### `activeStoryGroupsProvider` -- who to put in the stories bar
///
/// `FutureProvider.autoDispose`, same "first page only, autoDispose,
/// retry disabled" convention as `businessStoriesProvider`
/// (`stories/presentation/story_public_provider.dart`, Part P-050).
/// Returns WHICH businesses currently have an active Story (via
/// `DiscoverRepository.fetchActiveStoryGroups`) -- `StoriesBarWidget`
/// (this part, next step) uses this list purely to know which
/// businesses to render a ring for; each `StoryRingWidget` still
/// independently fetches its own business's stories through the
/// EXISTING `businessStoriesProvider` (unmodified, per the Architecture
/// Rules), so a story that expires between this provider's fetch and
/// the ring's own fetch is still handled correctly by the ring itself
/// (which would then simply render nothing for that business) -- no
/// staleness bug from having two independent reads of overlapping data.
///
/// ### `discoverFeedProvider` -- the Recommended/general-content section
///
/// Reuses `FeedState` from `home_feed_provider.dart` (Part P-061)
/// as-is -- it is a generic "list + cursor + isLoadingMore" pagination
/// shape with no Home-specific field, so a second, duplicate class was
/// not written here. `DiscoverFeedNotifier` otherwise mirrors
/// `HomeFeedNotifier` method-for-method (`refresh()`/`loadMore()`, same
/// failure contract -- a failed `loadMore()` keeps already-loaded items
/// and rethrows -- same `autoDispose` + disabled-retry reasoning),
/// swapped only to call `DiscoverRepository.fetchDiscoverFeed` instead
/// of `FeedRepository.fetchHomeFeed`.
///
/// ### Wrap-around (never-dry Discover)
///
/// Discover now serves the same ranking tiers Home does (minus the
/// followed and own content), and it never runs dry either: a page near
/// the end wraps around to the top, so it can repeat what is already on
/// screen. [DiscoverFeedNotifier.loadMore] therefore drops items already
/// loaded and stops once a page adds nothing new, exactly as
/// `HomeFeedNotifier.loadMore` does — one contract, two feeds.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../feed/domain/feed_item_entity.dart';
import '../../feed/presentation/home_feed_provider.dart' show FeedState;
import '../data/discover_repository.dart';
import '../domain/active_story_group_entity.dart';

final activeStoryGroupsProvider =
    FutureProvider.autoDispose<List<ActiveStoryGroup>>((ref) async {
      return ref.watch(discoverRepositoryProvider).fetchActiveStoryGroups();
    }, retry: (retryCount, error) => null);

class DiscoverFeedNotifier extends AsyncNotifier<FeedState> {
  @override
  Future<FeedState> build() async {
    final page =
        await ref.watch(discoverRepositoryProvider).fetchDiscoverFeed();
    return FeedState(items: page.items, nextCursor: page.nextCursor);
  }

  /// Discards local state and fetches a genuine fresh first page --
  /// identical contract to `HomeFeedNotifier.refresh()`.
  Future<void> refresh() async {
    state = const AsyncValue<FeedState>.loading();
    state = await AsyncValue.guard<FeedState>(() async {
      final page =
          await ref.read(discoverRepositoryProvider).fetchDiscoverFeed();
      return FeedState(items: page.items, nextCursor: page.nextCursor);
    });
  }

  /// Appends the next page using the current `nextCursor` -- identical
  /// contract to `HomeFeedNotifier.loadMore()`: no-op while a load is in
  /// flight, once `nextCursor` is `null`, or while the last attempt is
  /// still marked failed (the Retry row clears that). Repeats the
  /// backend's wrap-around serves are dropped, and a page that adds
  /// nothing new ends the list instead of growing forever.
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
          .read(discoverRepositoryProvider)
          .fetchDiscoverFeed(cursor: current.nextCursor);
      if (!ref.mounted) return;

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

  /// Identity of one Discover row, used to drop the repeats the
  /// backend's wrap-around serves once a user has scrolled a cycle.
  static String _feedKey(FeedItem item) => '${item.contentType}:${item.id}';
}

/// Exposes [DiscoverFeedNotifier] to the rest of the app. `autoDispose`
/// and retry-disabled on purpose -- see the class docstring above.
final discoverFeedProvider =
    AsyncNotifierProvider.autoDispose<DiscoverFeedNotifier, FeedState>(
      DiscoverFeedNotifier.new,
      retry: (retryCount, error) => null,
    );
