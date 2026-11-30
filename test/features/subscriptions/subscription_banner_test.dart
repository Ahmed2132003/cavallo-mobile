import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/features/subscriptions/domain/subscription_entities.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/providers/subscription_providers.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/subscription_banner.dart';
// ASSUMPTION: generated l10n path. Fix this one line if it differs.
import 'package:social_commerce_app/l10n/app_localizations.dart';

final DateTime _now = DateTime.utc(2026, 11, 30, 12);

SubscriptionStateEntity _sub({
  String plan = 'free',
  bool locked = false,
  int? trialDays,
  int? paidDays,
}) => SubscriptionStateEntity(
  status: 'active',
  state: 'active',
  isFeatured: false,
  locked: locked,
  plan: SubscriptionPlanRef(code: plan),
  trialEndsAt: trialDays == null ? null : _now.add(Duration(days: trialDays)),
  periodEnd: paidDays == null ? null : _now.add(Duration(days: paidDays)),
);

Future<void> _pump(
  WidgetTester tester,
  SubscriptionStateEntity? sub, {
  Locale locale = const Locale('ar'),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        mySubscriptionProvider.overrideWith((ref) async => sub),
        subscriptionClockProvider.overrideWithValue(() => _now),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: SubscriptionBanner()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('trial with 5 days left: normal banner, no purge note', (
    tester,
  ) async {
    await _pump(tester, _sub(trialDays: 5));
    expect(find.byKey(const Key('subscription-banner-trialEnding')), findsOne);
    expect(
      find.byKey(const Key('subscription-banner-purge-note')),
      findsNothing,
    );
  });

  testWidgets('trial with 2 days left: urgent banner mentions purge', (
    tester,
  ) async {
    await _pump(tester, _sub(trialDays: 2));
    expect(find.byKey(const Key('subscription-banner-trialUrgent')), findsOne);
    expect(find.byKey(const Key('subscription-banner-purge-note')), findsOne);
  });

  testWidgets('trial with 10 days left: hidden', (tester) async {
    await _pump(tester, _sub(trialDays: 10));
    expect(
      find.byKey(const Key('subscription-banner-trialEnding')),
      findsNothing,
    );
    expect(find.byKey(const Key('subscription-banner-action')), findsNothing);
  });

  testWidgets('paid ending soon: renew banner', (tester) async {
    await _pump(
      tester,
      _sub(plan: 'pro', paidDays: 4),
      locale: const Locale('en'),
    );
    expect(find.byKey(const Key('subscription-banner-paidEnding')), findsOne);
    expect(find.text('Renew'), findsOne);
  });

  testWidgets('locked or no subscription: hidden', (tester) async {
    await _pump(tester, _sub(locked: true, trialDays: 1));
    expect(
      find.byKey(const Key('subscription-banner-trialUrgent')),
      findsNothing,
    );
    await _pump(tester, null);
    expect(find.byKey(const Key('subscription-banner-action')), findsNothing);
  });

  testWidgets('Arabic locale lays the banner out RTL', (tester) async {
    await _pump(tester, _sub(trialDays: 5));
    final ctx = tester.element(find.byType(SubscriptionBanner));
    expect(Directionality.of(ctx), TextDirection.rtl);
  });
}
