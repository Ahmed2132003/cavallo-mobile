/// Part P-007 scope: centralized route name/path constants for the app's
/// [GoRouter] table (see `app_router.dart`).
///
/// No feature should hardcode a path string or route name directly —
/// always reference these constants (with `context.goNamed(...)` /
/// `context.pushNamed(...)`) so a path can change in exactly one place
/// without hunting through every feature screen.
///
/// ### Part P-028C1 addition — [businessOnboarding] / [businessOnboardingPath]
///
/// P-028B's own handoff note left these unadded on purpose ("RouteNames
/// has no businessOnboarding/businessProfileEdit entries yet — P-028C
/// should add the real, permanent names"). This part (P-028C1) adds the
/// onboarding entry only — it owns the router-gate half of the original
/// P-028C scope. The edit-screen route (`businessProfileEdit`) is
/// deliberately NOT added here — that stays Part P-028C2's job, per the
/// split of the original P-028C spec into two parts for length reasons.
///
/// Path chosen: `/business-onboarding` — kebab-case, consistent with
/// this file's only other multi-word path ([businessConsolePath],
/// `/business-console`). P-028B's own test file used a throwaway local
/// route (`'businessOnboarding'` / `'/onboarding'`) inside its own test
/// only, explicitly flagged as not the real permanent one — this is the
/// real one.
///
/// ### Part P-028C2 addition — [businessProfileEdit] / [businessProfileEditPath]
///
/// The other half of the same handoff note, added now by the part that
/// actually builds the screen behind it (`BusinessProfileEditScreen`).
/// Nothing above it changed: P-028C1's two constants, and every
/// pre-existing P-007 constant, are untouched — this is a purely
/// additive edit, per this project's "don't redesign a prior part's
/// work unless the real backend contract forces it" convention.
///
/// ### Part P-033 addition — [productList] / [productForm]
///
/// This part's own spec: "Wire routes for this list/create/edit flow,
/// reachable from the business console area (even though the full
/// Business Console shell itself isn't built until Phase 14 — for now,
/// reach these screens via a simple route the router exposes)." Both
/// live under `/business-console/products...` — nested under the
/// existing [businessConsolePath] segment rather than a new top-level
/// one, since that's exactly where this part's spec says they belong
/// once Phase 14 gives them a real navigational home; nesting the path
/// now means Phase 14 only has to change how they're *reached*, not the
/// paths themselves.
///
/// [productForm] deliberately has NO `:id` path parameter, unlike
/// [productDetail]/[businessProfile]/[chatThread] — see this class's
/// own [productFormPath] doc for why.
///
/// ### Part P-040 addition — [moderation] / [moderationReview]
///
/// The in-app moderator review UI (`lib/features/moderation/`). Both
/// paths sit under one `/moderation` prefix on purpose: the router's
/// role gate (`app_router.dart`) protects the whole prefix in one check,
/// so a future moderation screen added under it is gated automatically.
/// Neither entry appears in any menu-driven allow-list — gating is done
/// by the redirect guard itself, not by hiding a link.
///
/// ### Part P-083 addition — [storyList] / [businessAnalytics]
///
/// The two Business Console destinations that had no route yet. Both
/// sit under the existing `/business-console` prefix, so the router's
/// Business-only gate (`app_router.dart`) covers them automatically,
/// exactly like [productListPath] / [contentListPath]. They are the
/// roots of branches 2 (Stories) and 3 (Analytics) of the console's
/// `StatefulShellRoute`. Nothing pre-existing changed: every earlier
/// constant keeps its name and path.
class RouteNames {
  static const String subscriptionCheckout = 'subscriptionCheckout';
  RouteNames._();

  // --- Route names (used with context.goNamed / context.pushNamed) ---
  static const String splash = 'splash';
  static const String login = 'login';
  static const String register = 'register';

  /// Forgot-password flow (placeholder screens for now; the real screens
  /// come next). Public, signed-out only, like [login] / [register].
  static const String forgotPassword = 'forgotPassword';
  static const String forgotPasswordVerify = 'forgotPasswordVerify';
  static const String forgotPasswordNewPassword = 'forgotPasswordNewPassword';

  /// Policy pages (Paymob review). Open to signed-in and signed-out users.
  static const String legalPrivacy = 'legalPrivacy';
  static const String legalTerms = 'legalTerms';
  static const String legalRefund = 'legalRefund';
  static const String legalContact = 'legalContact';
  static const String home = 'home';
  static const String discover = 'discover';
  static const String search = 'search';
  static const String businessProfile = 'businessProfile';
  static const String productDetail = 'productDetail';
  static const String chatList = 'chatList';
  static const String chatThread = 'chatThread';
  static const String notifications = 'notifications';

  /// Part P-082: the notification preferences screen, opened from the
  /// notification center's app bar.
  static const String notificationPreferences = 'notificationPreferences';
  static const String businessConsole = 'businessConsole';

  /// Part P-028C1: the "complete your business profile" onboarding
  /// screen (`BusinessOnboardingScreen`, Part P-028B) a Business-type
  /// user with no `BusinessProfile` yet is routed into by
  /// `app_router.dart`'s redirect guard.
  static const String businessOnboarding = 'businessOnboarding';

  /// Part P-028C2: the authenticated Business user's own profile EDIT
  /// screen (`BusinessProfileEditScreen`) — the entry P-028B's handoff
  /// note named ("RouteNames has no businessOnboarding/
  /// businessProfileEdit entries yet") and P-028C1 deliberately left
  /// unadded, since it owns only the onboarding half of the original
  /// P-028C scope.
  ///
  /// Distinct from [businessProfile], which is the PUBLIC, customer-
  /// facing "view some business by id" screen (Part P-029) — this one
  /// takes no id at all: the backend resolves "my own profile" strictly
  /// from `request.user` (Part P-026's IDOR-safe `/businesses/me/`
  /// endpoint), so there is deliberately no id to put in the path.
  static const String businessProfileEdit = 'businessProfileEdit';

  /// Part P-033: the signed-in Business user's own product list
  /// (`ProductListScreen`), backed by `ownProductsProvider`. Same "no id
  /// — resolved from `request.user`" reasoning as [businessProfileEdit].
  static const String productList = 'productList';

  /// Part P-033: the shared create/edit product form (`ProductFormScreen`).
  /// See [productFormPath]'s own doc for why this takes no `:id`.
  static const String productForm = 'productForm';

  /// Part P-040: the moderator's pending-content queue
  /// (`ModerationQueueScreen`). Reachable only by accounts with
  /// `is_moderator` or `is_staff` — see [moderationPath].
  static const String moderation = 'moderation';

  /// Part P-040: the single-item review screen
  /// (`ModerationReviewScreen`). See [moderationReviewPath] for how the
  /// item is handed to it.
  static const String moderationReview = 'moderationReview';

  /// Part P-044: the signed-in Business user's own Post/Reel list
  /// (`ContentListScreen`), backed by `ownContentProvider`. Same "no id
  /// — resolved from `request.user`" reasoning as [productList].
  static const String contentList = 'contentList';

  /// Part P-044: the Post creation form (`PostFormScreen`). Create-only
  /// (no edit mode, unlike [productForm]) — see that screen's own
  /// docstring for why. Reached from [contentList]'s own "New Post"
  /// action.
  static const String postForm = 'postForm';

  /// Part P-044: the Reel creation form (`ReelFormScreen`). Same
  /// create-only reasoning as [postForm]. Reached from [contentList]'s
  /// own "New Reel" action.
  static const String reelForm = 'reelForm';

  /// Part P-051: the Story creation form (`StoryCreationScreen`).
  /// Create-only, same reasoning as [postForm]/[reelForm]. Distinct
  /// from [storyViewer] (P-050's PUBLIC, customer-facing "watch this
  /// business's Stories" screen) — this one is the Business account's
  /// own upload flow. Not nested under [contentListPath]: Stories has
  /// its own queue-backed background-retry upload flow
  /// (`StoryUploadQueueNotifier`), not `ownContentProvider` like
  /// Posts/Reels, so it gets its own `/business-console/stories/...`
  /// segment rather than joining [contentListPath]'s.
  static const String storyForm = 'storyForm';

  /// Part P-045: the public, by-id Post detail screen (`PostDetailScreen`).
  /// A genuinely new route — P-007's original skeleton never anticipated
  /// Posts/Reels as top-level routes, so this is an additive routing
  /// change, not a placeholder replacement like [productDetail]'s route
  /// was. No gate of its own in `app_router.dart` — an ordinary protected
  /// route, same as [productDetail].
  static const String postDetail = 'postDetail';

  /// Part P-045: the public, by-id Reel detail screen (`ReelDetailScreen`).
  /// Same reasoning as [postDetail].
  static const String reelDetail = 'reelDetail';

  /// Part P-050: the customer-facing Story viewer (`StoryViewerScreen`)
  /// for one business's currently-visible Story sequence, reached from
  /// `StoryRingWidget` (this part). Uses [idParam], same convention as
  /// [businessProfilePath]/[productDetailPath]/[postDetailPath]/
  /// [reelDetailPath] — this router always names its path segment `id`
  /// regardless of what it semantically identifies (here: a business
  /// id, exactly like [businessProfilePath]). Its natural entry point
  /// (Phase 10's Discover screen stories bar, P-062) doesn't exist yet
  /// — reachable for now via direct navigation from wherever
  /// `StoryRingWidget` is placed, same precedent as [postDetail]/
  /// [reelDetail] being reachable before Phase 10's Feed existed.
  static const String storyViewer = 'storyViewer';

  /// Part P-083: the Business Console's own Stories list tab
  /// (`StoryListScreen`) — the signed-in Business user's own stories.
  /// Distinct from [storyForm] (the creation form) and [storyViewer]
  /// (the public, customer-facing viewer).
  static const String storyList = 'storyList';

  /// Part P-083: the Business Console's Analytics tab. Currently an
  /// `AnalyticsPlaceholderScreen`; Part P-085 replaces only the builder
  /// in `app_router.dart`, this route stays as it is.
  static const String businessAnalytics = 'businessAnalytics';

  /// Part BI-03 — the merchant's orders list (Business Console tab).
  static const String ordersList = 'ordersList';

  /// Part BI-03 — one order. Uses [idParam].
  static const String orderDetail = 'orderDetail';

  /// Part FL-02 — the subscription plans screen (Business only).
  static const String subscriptionPlans = 'subscriptionPlans';
  static const String subscriptionLocked = 'subscriptionLocked';

  /// Part BI-04 — one product's analytics (nested under [businessAnalytics]).
  /// Uses [idParam].
  static const String businessAnalyticsProduct = 'businessAnalyticsProduct';

  /// Part BI-04 — one post/reel's analytics (nested under
  /// [businessAnalytics]). Uses [analyticsContentTypeParam] and [idParam].
  static const String businessAnalyticsContent = 'businessAnalyticsContent';

  /// Path parameter holding 'post' or 'reel' for [businessAnalyticsContent].
  static const String analyticsContentTypeParam = 'type';

  // --- Route paths (used inside GoRoute(path: ...)) ---
  static const String splashPath = '/';
  static const String loginPath = '/login';
  static const String registerPath = '/register';

  /// Forgot-password step 1 (email).
  static const String forgotPasswordPath = '/forgot-password';

  /// Forgot-password step 2 (code). Needs the flow state: opened without it
  /// (cold start, deep link) the router sends the user back to
  /// [forgotPasswordPath].
  static const String forgotPasswordVerifyPath = '/forgot-password/verify';

  /// Forgot-password step 3 (new password). Same guard as
  /// [forgotPasswordVerifyPath].
  static const String forgotPasswordNewPasswordPath =
      '/forgot-password/new-password';
  static const String legalPrivacyPath = '/legal/privacy';
  static const String legalTermsPath = '/legal/terms';
  static const String legalRefundPath = '/legal/refund';
  static const String legalContactPath = '/legal/contact';
  static const String homePath = '/home';
  static const String discoverPath = '/discover';
  static const String searchPath = '/search';
  static const String businessProfilePath = '/business/:id';
  static const String productDetailPath = '/product/:id';
  static const String chatListPath = '/chat';
  static const String chatThreadPath = '/chat/:id';
  static const String notificationsPath = '/notifications';
  static const String notificationPreferencesPath =
      '/notifications/preferences';
  static const String businessConsolePath = '/business-console';

  /// Part P-028C1 — see [businessOnboarding]/this class's docstring.
  static const String businessOnboardingPath = '/business-onboarding';

  /// Part P-028C2 — see [businessProfileEdit].
  ///
  /// Kept on its own top-level segment rather than under
  /// [businessProfilePath] (`/business/:id`): that route is the public
  /// by-id screen, and hanging `/business/edit` off it would make
  /// `edit` indistinguishable from an id path-parameter value to
  /// `go_router`'s matcher. `/business-profile/edit` is unambiguous and
  /// still kebab-case, consistent with [businessConsolePath] and
  /// [businessOnboardingPath].
  static const String businessProfileEditPath = '/business-profile/edit';

  /// Part P-033 — see [productList].
  static const String productListPath = '/business-console/products';

  /// Part P-033 — see [productForm].
  ///
  /// No `:id` segment: unlike [productDetailPath] (the PUBLIC,
  /// customer-facing "view this exact product" screen, Part P-034,
  /// looked up fresh by id), this is "my own product form," reached
  /// only from [productListPath]'s own screen, which already holds the
  /// full [Product] object in memory (`ownProductsProvider`) — there is
  /// nothing to look up. Edit mode is signalled by passing that
  /// `Product` as `context.pushNamed(...)`'s `extra:` argument instead
  /// (read back via `GoRouterState.extra` in `app_router.dart`); `extra`
  /// being absent/null means create mode. See `ProductFormScreen`'s own
  /// docstring for why this screen takes no `RouteNames` dependency of
  /// its own at all — the caller (this route's own builder) supplies
  /// navigation.
  static const String productFormPath = '/business-console/products/form';

  /// Part P-040 — see [moderation].
  ///
  /// Gated in `app_router.dart`'s `redirect` callback: a signed-in user
  /// whose session has neither `isModerator` nor `isStaff` is sent to
  /// [homePath] no matter how they got here (`context.go`, a deep link,
  /// a restored location). The gate covers this path and everything
  /// under `/moderation/`.
  static const String moderationPath = '/moderation';

  /// Part P-040 — see [moderationReview].
  ///
  /// No `:id` segment, for the same reason as [productFormPath]: the
  /// queue screen already holds the full queue item, which is handed
  /// over as `context.pushNamed(..., extra: item)` instead of being
  /// looked up again. A location reached WITHOUT that `extra` (a deep
  /// link, an app restore) has nothing to show, so the router's redirect
  /// sends it back to [moderationPath] rather than building a broken
  /// screen.
  static const String moderationReviewPath = '/moderation/review';

  /// Part P-044 — see [contentList]. Nested under [businessConsolePath],
  /// same convention as [productListPath].
  static const String contentListPath = '/business-console/content';

  /// Part P-044 — see [postForm]. No `:id` segment — create-only, same
  /// reasoning as [productFormPath] minus the edit-mode `extra:`
  /// (`PostFormScreen` takes none).
  static const String postFormPath = '/business-console/content/post';

  /// Part P-044 — see [reelForm]. Same shape as [postFormPath].
  static const String reelFormPath = '/business-console/content/reel';

  /// Part P-051 — see [storyForm]. Own segment under [businessConsolePath]
  /// rather than under [contentListPath] — see [storyForm]'s own doc for
  /// why.
  static const String storyFormPath = '/business-console/stories/create';

  /// Part P-045 — see [postDetail]. Uses [idParam], same convention as
  /// [productDetailPath]/[businessProfilePath]/[chatThreadPath].
  static const String postDetailPath = '/post/:id';

  /// Part P-045 — see [reelDetail]. Same shape as [postDetailPath].
  static const String reelDetailPath = '/reel/:id';

  /// Part P-050 — see [storyViewer].
  static const String storyViewerPath = '/stories/:id';

  /// Part P-083 — see [storyList]. Sibling of [storyFormPath]
  /// (`/business-console/stories/create`); the two don't collide because
  /// [storyFormPath] is its own top-level route, not a child of this one.
  static const String storyListPath = '/business-console/stories';

  /// Part P-083 — see [businessAnalytics].
  static const String businessAnalyticsPath = '/business-console/analytics';

  /// Part BI-03 — see [ordersList]. Under `/business-console`, so the
  /// Business-only gate in the router covers it.
  static const String ordersListPath = '/business-console/orders';

  /// Part BI-03 — see [orderDetail].
  static const String orderDetailPath = '/business-console/orders/:id';

  /// Part FL-02 — see [subscriptionPlans]. Under `/business-console`, so the
  /// Business-only gate covers it; top-level, so it opens above the shell.
  static const String subscriptionPlansPath =
      '/business-console/subscription/plans';
  // Part FL-04. Top-level (outside /business-console) so the screen is
  // reachable while everything else is locked.
  static const String subscriptionLockedPath = '/subscription-locked';

  /// Part BI-04 — see [businessAnalyticsProduct]. The router registers it as
  /// the child path `product/:id` of [businessAnalyticsPath], so the full
  /// location is this one. Under `/business-console`: Business-only gate.
  static const String businessAnalyticsProductPath =
      '/business-console/analytics/product/:id';

  /// Part BI-04 — see [businessAnalyticsContent]. The router registers it as
  /// the child path `content/:type/:id` of [businessAnalyticsPath].
  static const String businessAnalyticsContentPath =
      '/business-console/analytics/content/:type/:id';

  /// Part P-113: the Saved screen (Posts / Reels / Products tabs), tab 3 of
  /// the Customer bottom bar and a Profile hub row for every account type.
  /// The name and path are added in STEP 1 so the navigation manifest
  /// compiles; the GoRoute itself is added in P-113 STEP 2.
  static const String saved = 'saved';
  static const String savedPath = '/saved';

  /// Part P-113: the Profile & Settings hub, tab 5 for every account type.
  /// Same staging as [saved]: name and path now, GoRoute in STEP 2, real
  /// screen in STEP 3.
  static const String profile = 'profile';

  /// Part P-116B: "Edit my profile" (display name + photo) for every account
  /// type. Top-level (opens above the shell), reached from a Profile hub row.
  static const String profilePath = '/profile';
  static const String editMyProfile = 'editMyProfile';
  static const String editMyProfilePath = '/profile/edit';

  /// Path-parameter key shared by [businessProfilePath], [productDetailPath],
  /// [chatThreadPath], [postDetailPath], [reelDetailPath] and
  /// [storyViewerPath].
  static const String idParam = 'id';
}
