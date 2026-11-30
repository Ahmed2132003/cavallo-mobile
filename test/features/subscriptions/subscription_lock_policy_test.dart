import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/subscription_lock_policy.dart';
import 'package:social_commerce_app/routing/route_names.dart';

String? _r(
  String location, {
  bool business = true,
  bool staff = false,
  bool locked = false,
  bool resolved = true,
}) => subscriptionLockRedirect(
  location: location,
  isBusinessAccount: business,
  isStaffOrModerator: staff,
  locked: locked,
  resolved: resolved,
);

void main() {
  group('subscriptionLockRedirect', () {
    test('business unlocked: console is untouched', () {
      expect(_r(RouteNames.businessConsolePath), isNull);
    });
    test('business locked: everything else goes to the locked screen', () {
      expect(
        _r(RouteNames.businessConsolePath, locked: true),
        RouteNames.subscriptionLockedPath,
      );
      expect(
        _r(RouteNames.homePath, locked: true),
        RouteNames.subscriptionLockedPath,
      );
    });
    test(
      'business locked: plans, plans sub-paths and locked screen allowed',
      () {
        expect(_r(RouteNames.subscriptionPlansPath, locked: true), isNull);
        expect(
          _r('/business-console/subscription/checkout', locked: true),
          isNull,
        );
        expect(_r(RouteNames.subscriptionLockedPath, locked: true), isNull);
      },
    );
    test('prefix boundary: a sibling path is not exempt', () {
      expect(
        _r('/business-console/subscription-x', locked: true),
        RouteNames.subscriptionLockedPath,
      );
    });
    test('customer: never locked, kept off the locked screen', () {
      expect(_r(RouteNames.homePath, business: false, locked: true), isNull);
      expect(
        _r(RouteNames.subscriptionLockedPath, business: false),
        RouteNames.homePath,
      );
    });
    test('moderator/staff (even business-typed) are never locked', () {
      expect(_r(RouteNames.homePath, staff: true, locked: true), isNull);
      expect(
        _r(RouteNames.subscriptionLockedPath, staff: true),
        RouteNames.homePath,
      );
    });
    test('unlocked + resolved leaves the locked screen; unresolved stays', () {
      expect(
        _r(RouteNames.subscriptionLockedPath),
        RouteNames.businessConsolePath,
      );
      expect(_r(RouteNames.subscriptionLockedPath, resolved: false), isNull);
    });
  });
}
