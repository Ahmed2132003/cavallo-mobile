import '../domain/subscription_entities.dart';

enum SubscriptionBannerKind { trialEnding, trialUrgent, paidEnding }

class SubscriptionBannerInfo {
  const SubscriptionBannerInfo({required this.kind, required this.days});
  final SubscriptionBannerKind kind;
  final int days;
}

const int kSubscriptionWarnDays = 7;
const int kSubscriptionUrgentDays = 3;

bool isFreePlan(SubscriptionStateEntity s) => s.plan?.code == 'free';

/// Whole days (rounded up, never negative) from [now] to [end].
int? daysUntil(DateTime? end, DateTime now) {
  if (end == null) return null;
  final int minutes = end.difference(now).inMinutes;
  if (minutes <= 0) return 0;
  return (minutes / Duration.minutesPerDay).ceil();
}

/// Free plan -> counts to `trialEndsAt`; paid -> `periodEnd`. The explicit
/// dates win; `daysLeft` is only a fallback when the date is missing.
SubscriptionBannerInfo? subscriptionBannerFor(
  SubscriptionStateEntity? s,
  DateTime now,
) {
  if (s == null || s.locked) return null;
  final bool free = isFreePlan(s);
  int? days = daysUntil(free ? s.trialEndsAt : s.periodEnd, now);
  if (days == null) {
    final int? left = s.daysLeft;
    if (left != null) days = left < 0 ? 0 : left;
  }
  if (days == null || days > kSubscriptionWarnDays) return null;
  if (!free) {
    return SubscriptionBannerInfo(
      kind: SubscriptionBannerKind.paidEnding,
      days: days,
    );
  }
  return SubscriptionBannerInfo(
    kind:
        days <= kSubscriptionUrgentDays
            ? SubscriptionBannerKind.trialUrgent
            : SubscriptionBannerKind.trialEnding,
    days: days,
  );
}
