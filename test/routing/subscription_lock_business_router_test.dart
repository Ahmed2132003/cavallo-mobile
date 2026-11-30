import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:social_commerce_app/l10n/app_localizations.dart';
import 'package:social_commerce_app/routing/app_router.dart';
import 'package:social_commerce_app/routing/route_names.dart';
import '../features/subscriptions/subscription_test_harness.dart';

Future<GoRouter> _pump(WidgetTester tester, bool locked) async {
  final ProviderContainer container = buildBusinessContainer(
    backend: FakeSubscriptionBackend(locked: locked),
  );
  addTearDown(container.dispose);
  await primeBusinessContainer(container);
  final GoRouter router = container.read(appRouterProvider);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

String _path(GoRouter r) =>
    r.routerDelegate.currentConfiguration.uri.toString();

void main() {
  group('business account, subscription locked (Part FL-06)', () {
    testWidgets('cold start lands on the locked screen', (tester) async {
      final GoRouter router = await _pump(tester, true);
      expect(_path(router), RouteNames.subscriptionLockedPath);
      expect(find.byKey(const Key('subscription-locked-body')), findsOneWidget);
    });

    for (final String blocked in <String>[
      RouteNames.businessConsolePath,
      RouteNames.productListPath,
      RouteNames.businessAnalyticsPath,
      RouteNames.homePath,
      RouteNames.searchPath,
    ]) {
      testWidgets('$blocked is redirected to the locked screen', (
        tester,
      ) async {
        final GoRouter router = await _pump(tester, true);
        router.go(blocked);
        await tester.pumpAndSettle();
        expect(_path(router), RouteNames.subscriptionLockedPath);
      });
    }

    testWidgets('the plans screen stays reachable', (tester) async {
      final GoRouter router = await _pump(tester, true);
      router.go(RouteNames.subscriptionPlansPath);
      await tester.pumpAndSettle();
      expect(_path(router), RouteNames.subscriptionPlansPath);
    });

    testWidgets('the profile hub (settings + language) stays reachable', (
      tester,
    ) async {
      final GoRouter router = await _pump(tester, true);
      router.go(RouteNames.profilePath);
      // The profile hub reads real providers that fire network calls in a
      // widget test; only the router location matters here.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      tester.takeException();
      expect(_path(router), RouteNames.profilePath);
    });
  });

  group('business account, subscription not locked (Part FL-06)', () {
    testWidgets('the locked screen bounces to the console', (tester) async {
      final GoRouter router = await _pump(tester, false);
      router.goNamed(RouteNames.subscriptionLocked);
      await tester.pumpAndSettle();
      expect(_path(router), startsWith(RouteNames.businessConsolePath));
      expect(find.byKey(const Key('subscription-locked-body')), findsNothing);
    });

    testWidgets('console and plans are reachable', (tester) async {
      final GoRouter router = await _pump(tester, false);
      router.goNamed(RouteNames.businessConsole);
      await tester.pumpAndSettle();
      expect(_path(router), startsWith(RouteNames.businessConsolePath));
      router.go(RouteNames.subscriptionPlansPath);
      await tester.pumpAndSettle();
      expect(_path(router), RouteNames.subscriptionPlansPath);
    });
  });
}
