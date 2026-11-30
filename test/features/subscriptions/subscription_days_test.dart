import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/features/subscriptions/domain/subscription_entities.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/subscription_days.dart';

final DateTime _now = DateTime.utc(2026, 11, 30, 12);

SubscriptionStateEntity _sub({
  String plan = 'free',
  bool locked = false,
  DateTime? trialEndsAt,
  DateTime? periodEnd,
  int? daysLeft,
}) => SubscriptionStateEntity(
  status: 'active',
  state: 'active',
  isFeatured: false,
  locked: locked,
  plan: SubscriptionPlanRef(code: plan),
  trialEndsAt: trialEndsAt,
  periodEnd: periodEnd,
  daysLeft: daysLeft,
);

void main() {
  group('daysUntil', () {
    test('rounds up and never goes negative', () {
      expect(daysUntil(_now.add(const Duration(hours: 1)), _now), 1);
      expect(daysUntil(_now.add(const Duration(days: 3)), _now), 3);
      expect(daysUntil(_now.subtract(const Duration(days: 2)), _now), 0);
      expect(daysUntil(null, _now), isNull);
    });
  });

  group('subscriptionBannerFor', () {
    test('null / locked -> no banner', () {
      expect(subscriptionBannerFor(null, _now), isNull);
      expect(
        subscriptionBannerFor(
          _sub(locked: true, trialEndsAt: _now.add(const Duration(days: 1))),
          _now,
        ),
        isNull,
      );
    });
    test('trial: hidden above 7 days, shown at 7', () {
      expect(
        subscriptionBannerFor(
          _sub(trialEndsAt: _now.add(const Duration(days: 8))),
          _now,
        ),
        isNull,
      );
      final info = subscriptionBannerFor(
        _sub(trialEndsAt: _now.add(const Duration(days: 7))),
        _now,
      );
      expect(info?.kind, SubscriptionBannerKind.trialEnding);
      expect(info?.days, 7);
    });
    test('trial: urgent from 3 days', () {
      final info = subscriptionBannerFor(
        _sub(trialEndsAt: _now.add(const Duration(days: 3))),
        _now,
      );
      expect(info?.kind, SubscriptionBannerKind.trialUrgent);
    });
    test('paid: ends within 7 days -> paidEnding; far -> none', () {
      expect(
        subscriptionBannerFor(
          _sub(plan: 'pro', periodEnd: _now.add(const Duration(days: 5))),
          _now,
        )?.kind,
        SubscriptionBannerKind.paidEnding,
      );
      expect(
        subscriptionBannerFor(
          _sub(plan: 'pro', periodEnd: _now.add(const Duration(days: 20))),
          _now,
        ),
        isNull,
      );
    });
    test('falls back to daysLeft when the date is missing', () {
      expect(
        subscriptionBannerFor(_sub(daysLeft: 2), _now)?.kind,
        SubscriptionBannerKind.trialUrgent,
      );
      expect(subscriptionBannerFor(_sub(), _now), isNull);
    });
  });
}
