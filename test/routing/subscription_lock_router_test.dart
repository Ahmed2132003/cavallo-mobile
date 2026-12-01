import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:social_commerce_app/features/auth/domain/user_entity.dart';
import 'package:social_commerce_app/features/auth/presentation/session_provider.dart';
import 'package:social_commerce_app/features/business_profile/data/business_profile_public_repository.dart';
import 'package:social_commerce_app/features/business_profile/domain/business_profile_entity.dart';
import 'package:social_commerce_app/features/business_profile/domain/business_profile_public_repository.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/providers/subscription_providers.dart';
import 'package:social_commerce_app/routing/app_router.dart';
import 'package:social_commerce_app/routing/route_names.dart';

class _FakeSessionNotifier extends SessionNotifier {
  _FakeSessionNotifier(this._value);
  final User? _value;
  @override
  Future<User?> build() async => _value;
}

class _FakeProfileRepo implements BusinessProfilePublicRepository {
  @override
  Future<BusinessProfile?> fetchPublicProfile(int id) async => null;
}

const _customer = User(
  id: 1,
  email: 'c@example.com',
  accountType: AccountType.customer,
  isModerator: false,
  isStaff: false,
);
const _moderator = User(
  id: 3,
  email: 'm@example.com',
  accountType: AccountType.customer,
  isModerator: true,
  isStaff: false,
);

Future<GoRouter> _pump(
  WidgetTester tester,
  User user,
  List<int> fetches,
) async {
  final container = ProviderContainer(
    overrides: [
      sessionProvider.overrideWith(() => _FakeSessionNotifier(user)),
      businessProfilePublicRepositoryProvider.overrideWithValue(
        _FakeProfileRepo(),
      ),
      mySubscriptionProvider.overrideWith((ref) async {
        fetches.add(1);
        return null;
      }),
    ],
  );
  addTearDown(container.dispose);
  await container.read(sessionProvider.future);
  final router = container.read(appRouterProvider);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

String _path(GoRouter r) =>
    r.routerDelegate.currentConfiguration.uri.toString();

void main() {
  group('subscription lock gate (Part FL-04) — non-business accounts', () {
    testWidgets('customer is bounced from the locked screen to /home', (
      tester,
    ) async {
      final fetches = <int>[];
      final router = await _pump(tester, _customer, fetches);
      router.goNamed(RouteNames.subscriptionLocked);
      await tester.pumpAndSettle();
      expect(_path(router), RouteNames.homePath);
      expect(fetches, isEmpty, reason: 'customers never fetch subscription');
    });

    testWidgets('moderator is bounced from the locked screen to /home', (
      tester,
    ) async {
      final fetches = <int>[];
      final router = await _pump(tester, _moderator, fetches);
      router.goNamed(RouteNames.subscriptionLocked);
      await tester.pumpAndSettle();
      expect(_path(router), RouteNames.homePath);
      expect(fetches, isEmpty);
    });

    testWidgets('customer is never redirected to the locked screen', (
      tester,
    ) async {
      final fetches = <int>[];
      final router = await _pump(tester, _customer, fetches);
      router.goNamed(RouteNames.search);
      await tester.pumpAndSettle();
      expect(_path(router), RouteNames.searchPath);
    });
  });
}
