/// Part P-061 scope: abstract contract for the Home Feed data source â€”
/// same interface-segregation pattern as every other feature
/// (`ProductRepository`, `PostRepository`, ...): the presentation layer
/// depends on this, never on `FeedRepositoryImpl` directly.
library;

import 'feed_page_entity.dart';

abstract class FeedRepository {
  /// `cursor == null` â†’ first page. The backend serves it in ranking
  /// tiers (follows, interested, similar, nearby, suggestions, older
  /// follows, own content) and wraps around when a user reaches the
  /// end, so a later page can legitimately repeat content that is
  /// already on screen. `cursor` non-null â†’ whatever
  /// `FeedPage.nextCursor` returned from the previous call, passed
  /// back completely unmodified.
  Future<FeedPage> fetchHomeFeed({String? cursor});
}
