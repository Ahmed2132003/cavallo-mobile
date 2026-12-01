import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/subscription_repository_impl.dart';
import '../../domain/subscription_entities.dart';
import '../../domain/subscription_repository.dart';

/// Part FL-01 — Riverpod wiring for subscriptions (no UI).
final Provider<SubscriptionRepository> subscriptionRepositoryProvider =
    Provider<SubscriptionRepository>((Ref ref) {
      return SubscriptionRepositoryImpl(ref.watch(dioClientProvider));
    });

/// Riverpod 3 retries a failed provider automatically (10 times, 200 ms ->
/// 6.4 s backoff). That is the wrong policy for subscription state: a failed
/// fetch is already rendered as "unknown" by the banner, the storage widget
/// and the lock gate (all of which treat error/loading as "not locked"), and
/// every scheduled retry leaves a live backoff [Timer] behind - which widget
/// tests report as "A Timer is still pending even after the widget tree was
/// disposed" and which, in the app, keeps hammering an unreachable API in the
/// background. The screens refresh explicitly with `ref.invalidate(...)`, so
/// no automatic retry is wanted here.
Duration? _noAutomaticRetry(int retryCount, Object error) => null;

/// Catalog plans (public endpoint). Refresh with `ref.invalidate(plansProvider)`.
final FutureProvider<List<PlanEntity>> plansProvider =
    FutureProvider<List<PlanEntity>>((Ref ref) {
      return ref.watch(subscriptionRepositoryProvider).getPlans();
    }, retry: _noAutomaticRetry);

/// The business's own subscription; `null` data = no subscription (404).
/// autoDispose so a state never survives into another login. Refresh with
/// `ref.invalidate(mySubscriptionProvider)` (e.g. after a checkout completes).
final FutureProvider<SubscriptionStateEntity?> mySubscriptionProvider =
    FutureProvider.autoDispose<SubscriptionStateEntity?>((Ref ref) {
      return ref.watch(subscriptionRepositoryProvider).getMySubscription();
    }, retry: _noAutomaticRetry);

/// `true` only when the server says `locked`. Loading, error and "no
/// subscription" all read as NOT locked (the server enforces the real gate
/// with 403 `SUBSCRIPTION_REQUIRED`). Only watch it for business accounts.
final Provider<bool> isBusinessLockedProvider = Provider.autoDispose<bool>((
  Ref ref,
) {
  return ref.watch(mySubscriptionProvider).value?.locked ?? false;
});

/// Injectable clock so banner/locked-screen day maths are testable.
final Provider<DateTime Function()> subscriptionClockProvider =
    Provider<DateTime Function()>((Ref ref) => DateTime.now);
