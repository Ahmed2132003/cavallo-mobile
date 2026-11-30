import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:social_commerce_app/features/auth/domain/user_entity.dart';
import 'package:social_commerce_app/features/auth/presentation/session_provider.dart';
import 'package:social_commerce_app/features/business_profile/domain/business_profile_entity.dart';
import 'package:social_commerce_app/features/business_profile/presentation/business_profile_provider.dart';
import 'package:social_commerce_app/features/subscriptions/domain/subscription_entities.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/plans_screen.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/providers/subscription_providers.dart';
import 'package:social_commerce_app/main.dart';
import 'package:social_commerce_app/routing/app_router.dart';
import 'package:social_commerce_app/routing/route_names.dart';

/// Part FL-04b: lock gate for a Business account through the real
/// `SocialCommerceApp` + real `appRouterProvider`, same conventions as
/// `business_console_router_gate_test.dart` (hand-rolled fake notifiers).

const _business = User(
  id: 2,
  email: 'business@example.com',
  accountType: AccountType.business,
  isModerator: false,
  isStaff: false,
);

const _profile = BusinessProfile(
  id: 1,
  businessName: 'Ahmed Trading Co.',
  businessType: BusinessType.trader,
  country: 'Egypt',

  city: 'Cairo',
  isVerified: false,
);

const _lockedSub = SubscriptionStateEntity(
  status: 'expired',
  state: 'locked',
  isFeatured: false,
  locked: true,
  plan: SubscriptionPlanRef(code: 'free'),
);

const _openSub = SubscriptionStateEntity(
  status: 'active',
  state: 'active',
  isFeatured: false,
  locked: false,
  plan: SubscriptionPlanRef(code: 'pro'),
);

class _FakeSessionNotifier extends SessionNotifier {
  _FakeSessionNotifier(this._initial);

  final User? _initial;

  @override
  Future<User?> build() async => _initial;
}

class _FakeBusinessProfileNotifier extends BusinessProfileNotifier {
  _FakeBusinessProfileNotifier(this._initial);

  final BusinessProfile? _initial;

  @override
  Future<BusinessProfile?> build() async => _initial;
}

Future<GoRouter> _pumpApp(
  WidgetTester tester,
  SubscriptionStateEntity? sub,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionProvider.overrideWith(() => _FakeSessionNotifier(_business)),
        businessProfileProvider.overrideWith(
          () => _FakeBusinessProfileNotifier(_profile),
        ),
        mySubscriptionProvider.overrideWith((ref) async => sub),
        plansProvider.overrideWith((ref) async => const <PlanEntity>[]),
      ],
      child: SocialCommerceApp(),
    ),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(SocialCommerceApp)),
  );
  return container.read(appRouterProvider);
}

String _path(GoRouter r) =>
    r.routerDelegate.currentConfiguration.uri.toString();

void main() {
  group('Business lock gate (Part FL-04b)', () {
    testWidgets('locked business lands on the locked screen', (tester) async {
      final router = await _pumpApp(tester, _lockedSub);
      expect(_path(router), RouteNames.subscriptionLockedPath);
      expect(
        find.byKey(const Key('subscription-locked-choose-plan')),
        findsOne,
      );
    });

    testWidgets('locked: every other screen redirects back to the lock', (
      tester,
    ) async {
      final router = await _pumpApp(tester, _lockedSub);
      router.goNamed(RouteNames.search);
      await tester.pumpAndSettle();
      expect(_path(router), RouteNames.subscriptionLockedPath);
      router.goNamed(RouteNames.businessConsole);
      await tester.pumpAndSettle();
      expect(_path(router), RouteNames.subscriptionLockedPath);
    });

    testWidgets('locked: settings/language (profile) and plans stay open', (
      tester,
    ) async {
      final router = await _pumpApp(tester, _lockedSub);
      // The profile hub uses real providers that fire network calls in a
      // widget test; their failures are irrelevant here (we assert the
      // router's location), so settle with bounded pumps and drop them.
      Future<void> settle() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        tester.takeException();
      }

      router.goNamed(RouteNames.profile);
      await settle();
      expect(_path(router), RouteNames.profilePath);
      router.goNamed(RouteNames.editMyProfile);
      await settle();
      expect(_path(router), RouteNames.editMyProfilePath);
      router.goNamed(RouteNames.subscriptionPlans);
      await settle();
      expect(_path(router), RouteNames.subscriptionPlansPath);
      expect(find.byType(PlansScreen), findsOne);
    });

    testWidgets('locked: "choose a plan" opens the plans screen', (
      tester,
    ) async {
      await _pumpApp(tester, _lockedSub);
      await tester.tap(
        find.byKey(const Key('subscription-locked-choose-plan')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PlansScreen), findsOne);
    });

    testWidgets('unlocked business passes and never sees the lock', (
      tester,
    ) async {
      final router = await _pumpApp(tester, _openSub);
      expect(_path(router), isNot(RouteNames.subscriptionLockedPath));
      router.goNamed(RouteNames.search);
      await tester.pumpAndSettle();
      expect(_path(router), RouteNames.searchPath);
      expect(
        find.byKey(const Key('subscription-locked-choose-plan')),
        findsNothing,
      );
    });

    testWidgets('no subscription data (null) does not lock', (tester) async {
      final router = await _pumpApp(tester, null);
      router.goNamed(RouteNames.search);
      await tester.pumpAndSettle();
      expect(_path(router), RouteNames.searchPath);
    });
  });
}
