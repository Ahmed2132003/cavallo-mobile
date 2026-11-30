import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:social_commerce_app/features/subscriptions/domain/subscription_entities.dart';
import 'package:social_commerce_app/features/subscriptions/domain/subscription_repository.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/providers/subscription_providers.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/subscription_lock_policy.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/subscription_locked_screen.dart';
import 'package:social_commerce_app/l10n/app_localizations.dart';
import 'package:social_commerce_app/routing/route_names.dart';

const int _mb = 1024 * 1024;
final DateTime _now = DateTime(2026, 11, 30, 12);

class _QuotaExceeded implements Exception {
  const _QuotaExceeded();
}

/// Stateful fake server (FL-03 is not implemented: upgrade is faked here).
class _FakeBackend implements SubscriptionRepository {
  String planCode = 'free';
  bool locked = false;
  int quotaBytes = 100 * _mb;
  int usedBytes = 90 * _mb;
  DateTime? purgeAt;

  void upload(int bytes) {
    if (locked || usedBytes + bytes > quotaBytes) throw const _QuotaExceeded();
    usedBytes += bytes;
  }

  void expireTrial(DateTime purge) {
    locked = true;
    purgeAt = purge;
  }

  void fakeUpgrade() {
    planCode = 'pro';
    locked = false;
    quotaBytes = 1024 * _mb;
    purgeAt = null;
  }

  @override
  Future<SubscriptionStateEntity?> getMySubscription() async {
    return SubscriptionStateEntity(
      status: locked ? 'expired' : 'active',
      state: locked ? 'locked' : 'active',
      isFeatured: false,
      locked: locked,
      plan: SubscriptionPlanRef(code: planCode),
      purgeAt: purgeAt,
      quotaBytes: quotaBytes,
      usedBytes: usedBytes,
    );
  }

  @override
  Future<List<PlanEntity>> getPlans() async => const <PlanEntity>[];
  @override
  Future<CustomQuote> getCustomQuote(num gb) => throw UnimplementedError();
  @override
  Future<CheckoutResult> startCheckout({required String plan, num? gb}) =>
      throw UnimplementedError();
  @override
  Future<CheckoutStatus> getCheckoutStatus(int paymentId) =>
      throw UnimplementedError();
}

ProviderContainer _container(_FakeBackend backend) {
  final ProviderContainer container = ProviderContainer(
    retry: (int retryCount, Object error) => null,
    overrides: [
      subscriptionRepositoryProvider.overrideWithValue(backend),
      subscriptionClockProvider.overrideWithValue(() => _now),
    ],
  );
  addTearDown(container.dispose);
  container.listen(isBusinessLockedProvider, (prev, next) {});
  return container;
}

Future<void> _refresh(ProviderContainer c) async {
  c.invalidate(mySubscriptionProvider);
  await c.read(mySubscriptionProvider.future);
}

String? _redirect(ProviderContainer c, String location) {
  return subscriptionLockRedirect(
    location: location,
    isBusinessAccount: true,
    isStaffOrModerator: false,
    locked: c.read(isBusinessLockedProvider),
    resolved: c.read(mySubscriptionProvider).hasValue,
  );
}

void main() {
  test(
    'trial -> limit -> rejection -> fake upgrade -> success -> unlocked',
    () async {
      final _FakeBackend backend = _FakeBackend();
      final ProviderContainer c = _container(backend);

      // Trial, near the limit, not locked.
      final SubscriptionStateEntity? s = await c.read(
        mySubscriptionProvider.future,
      );
      expect(s?.locked, isFalse);
      expect(s?.remainingBytes, 10 * _mb);
      expect(_redirect(c, RouteNames.businessConsolePath), isNull);
      backend.upload(5 * _mb);

      // Over the limit: the server rejects, usage is unchanged.
      expect(() => backend.upload(6 * _mb), throwsA(isA<_QuotaExceeded>()));
      expect(backend.usedBytes, 95 * _mb);

      // Trial ends server-side; the refresh locks the business.
      backend.expireTrial(_now.add(const Duration(days: 5)));
      await _refresh(c);
      expect(c.read(isBusinessLockedProvider), isTrue);
      expect(
        _redirect(c, RouteNames.businessConsolePath),
        RouteNames.subscriptionLockedPath,
      );
      expect(_redirect(c, RouteNames.subscriptionPlansPath), isNull);
      expect(_redirect(c, RouteNames.subscriptionLockedPath), isNull);

      // Fake upgrade succeeds: unlocked, leaves the lock screen, uploads work.
      backend.fakeUpgrade();
      await _refresh(c);
      expect(c.read(isBusinessLockedProvider), isFalse);
      expect(
        _redirect(c, RouteNames.subscriptionLockedPath),
        RouteNames.businessConsolePath,
      );
      expect(_redirect(c, RouteNames.businessConsolePath), isNull);
      backend.upload(6 * _mb);
      expect(backend.usedBytes, 101 * _mb);
    },
  );

  testWidgets('locked screen -> choose plan -> fake upgrade -> console', (
    tester,
  ) async {
    final _FakeBackend backend =
        _FakeBackend()..expireTrial(_now.add(const Duration(days: 5)));
    final ProviderContainer c = _container(backend);
    await c.read(mySubscriptionProvider.future);

    final GoRouter router = GoRouter(
      initialLocation: RouteNames.businessConsolePath,
      redirect: (context, state) => _redirect(c, state.uri.path),
      routes: <RouteBase>[
        GoRoute(
          path: RouteNames.businessConsolePath,
          builder: (context, state) => const SizedBox(key: Key('console-stub')),
        ),
        GoRoute(
          path: RouteNames.subscriptionLockedPath,
          name: RouteNames.subscriptionLocked,
          builder: (context, state) => const SubscriptionLockedScreen(),
        ),
        GoRoute(
          path: RouteNames.subscriptionPlansPath,
          name: RouteNames.subscriptionPlans,
          builder:
              (context, state) =>
                  const Scaffold(body: SizedBox(key: Key('plans-stub'))),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final AppLocalizations l10n = lookupAppLocalizations(const Locale('en'));
    expect(find.byKey(const Key('console-stub')), findsNothing);
    expect(find.text(l10n.subLockedBodyTrial), findsOneWidget);
    expect(find.text(l10n.subLockedPurgeCountdown(5)), findsOneWidget);

    await tester.tap(find.byKey(const Key('subscription-locked-choose-plan')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('plans-stub')), findsOneWidget);

    backend.fakeUpgrade();
    await _refresh(c);
    router.pop();
    await tester.pumpAndSettle();
    router.refresh();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('console-stub')), findsOneWidget);
    expect(find.byKey(const Key('subscription-locked-body')), findsNothing);
  });
}
