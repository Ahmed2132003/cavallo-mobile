import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/subscription_lock_policy.dart';
import 'package:social_commerce_app/routing/route_names.dart';

String? _locked(String location) => subscriptionLockRedirect(
  location: location,
  isBusinessAccount: true,
  isStaffOrModerator: false,
  locked: true,
  resolved: true,
);

void main() {
  group('lock allowlist (Part FL-04b)', () {
    test('profile hub (settings + language), its edit child, plans pass', () {
      expect(_locked(RouteNames.profilePath), isNull);
      expect(_locked(RouteNames.editMyProfilePath), isNull);
      expect(_locked(RouteNames.subscriptionPlansPath), isNull);
      expect(_locked(RouteNames.subscriptionLockedPath), isNull);
    });
    test('sibling look-alike paths and other screens stay locked', () {
      expect(_locked('/profile-x'), RouteNames.subscriptionLockedPath);
      expect(_locked(RouteNames.savedPath), RouteNames.subscriptionLockedPath);
      expect(_locked(RouteNames.homePath), RouteNames.subscriptionLockedPath);
      expect(
        _locked(RouteNames.businessConsolePath),
        RouteNames.subscriptionLockedPath,
      );
    });
    test('unlocked business and non-business are unaffected by the list', () {
      expect(
        subscriptionLockRedirect(
          location: RouteNames.savedPath,
          isBusinessAccount: true,
          isStaffOrModerator: false,
          locked: false,
          resolved: true,
        ),
        isNull,
      );
      expect(
        subscriptionLockRedirect(
          location: RouteNames.savedPath,
          isBusinessAccount: false,
          isStaffOrModerator: false,
          locked: true,
          resolved: true,
        ),
        isNull,
      );
    });
  });
}
