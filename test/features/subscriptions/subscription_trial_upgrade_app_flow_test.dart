import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:social_commerce_app/core/network/subscription_required_bus.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/providers/subscription_providers.dart';
import 'package:social_commerce_app/l10n/app_localizations.dart';
import 'package:social_commerce_app/main.dart';
import 'package:social_commerce_app/routing/app_router.dart';
import 'package:social_commerce_app/routing/route_names.dart';
import 'subscription_test_harness.dart';

String _path(GoRouter r) =>
    r.routerDelegate.currentConfiguration.uri.toString();

void main() {
  testWidgets(
    'trial merchant: near limit -> rejected -> locked -> plans -> fake upgrade '
    '-> unlocked',
    (tester) async {
      final FakeSubscriptionBackend backend = FakeSubscriptionBackend();
      final ProviderContainer c = buildBusinessContainer(backend: backend);
      addTearDown(c.dispose);
      await primeBusinessContainer(c);
      final GoRouter router = c.read(appRouterProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const SocialCommerceApp(),
        ),
      );
      await tester.pumpAndSettle();

      final AppLocalizations l10n = lookupAppLocalizations(const Locale('en'));
      const Key lockedBody = Key('subscription-locked-body');

      // 1) Trial merchant close to the limit can still work.
      router.go(RouteNames.businessConsolePath);
      await tester.pumpAndSettle();
      expect(_path(router), startsWith(RouteNames.businessConsolePath));
      expect(find.byKey(lockedBody), findsNothing);
      backend.upload(5 * kMb);

      // 2) Over the limit: server rejects with subscription_required; the
      //    interceptor signals the bus; the app refreshes and locks.
      expect(
        () => backend.upload(6 * kMb),
        throwsA(isA<SubscriptionRequiredRejection>()),
      );
      SubscriptionRequiredBus.instance.signal();
      await tester.pumpAndSettle();
      expect(_path(router), RouteNames.subscriptionLockedPath);
      expect(find.text(l10n.subLockedBodyTrial), findsOneWidget);
      expect(
        find.byKey(const Key('subscription-locked-purge')),
        findsOneWidget,
      );

      // 3) Locked merchant can still open the plans screen, and come back.
      await tester.tap(
        find.byKey(const Key('subscription-locked-choose-plan')),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.plansEmpty), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byKey(lockedBody), findsOneWidget);

      // 4) Fake upgrade (FL-03 absent) + the refresh a successful checkout
      //    will trigger: the lock disappears and the console opens.

      backend.fakeUpgrade();
      c.invalidate(mySubscriptionProvider);
      await tester.pumpAndSettle();
      expect(find.byKey(lockedBody), findsNothing);
      expect(_path(router), startsWith(RouteNames.businessConsolePath));
      backend.upload(6 * kMb);
    },
  );
}
