import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/subscription_lock_policy.dart';
import 'package:social_commerce_app/routing/route_names.dart';

String? _business(
  String location, {
  bool locked = true,
  bool resolved = true,
  bool staffOrModerator = false,
}) => subscriptionLockRedirect(
  location: location,
  isBusinessAccount: true,
  isStaffOrModerator: staffOrModerator,
  locked: locked,
  resolved: resolved,
);

void main() {
  test('extra allow-list is exactly the profile hub (settings + language)', () {
    expect(kSubscriptionLockExtraAllowedPrefixes, <String>[
      RouteNames.profilePath,
    ]);
  });

  group('locked business account', () {
    test('plans, locked screen, profile hub and edit profile stay open', () {
      for (final String p in <String>[
        RouteNames.subscriptionPlansPath,
        RouteNames.subscriptionLockedPath,
        RouteNames.profilePath,
        RouteNames.editMyProfilePath,
      ]) {
        expect(_business(p), isNull, reason: p);
      }
    });

    test('everything else is sent to the locked screen', () {
      for (final String p in <String>[
        RouteNames.businessConsolePath,
        RouteNames.productListPath,
        RouteNames.businessAnalyticsPath,
        RouteNames.homePath,
        RouteNames.searchPath,
        RouteNames.savedPath,
      ]) {
        expect(_business(p), RouteNames.subscriptionLockedPath, reason: p);
      }
    });

    test('allow-list matches whole segments only', () {
      expect(
        _business('${RouteNames.profilePath}x'),
        RouteNames.subscriptionLockedPath,
      );
      expect(
        _business('${RouteNames.profilePath}-old'),
        RouteNames.subscriptionLockedPath,
      );
    });
  });

  group('unlocked business account', () {
    test('ordinary routes are untouched', () {
      expect(_business(RouteNames.productListPath, locked: false), isNull);
    });

    test('leaves the locked screen only once resolved', () {
      expect(
        _business(
          RouteNames.subscriptionLockedPath,
          locked: false,
          resolved: false,
        ),
        isNull,
      );
      expect(
        _business(RouteNames.subscriptionLockedPath, locked: false),
        RouteNames.businessConsolePath,
      );
    });
  });

  group('customer / moderator / staff are never locked', () {
    test('never redirected, even if the flag says locked', () {
      for (final String p in <String>[
        RouteNames.homePath,
        RouteNames.searchPath,
        RouteNames.profilePath,
      ]) {
        expect(
          subscriptionLockRedirect(
            location: p,
            isBusinessAccount: false,
            isStaffOrModerator: false,
            locked: true,
            resolved: true,
          ),
          isNull,
          reason: p,
        );
      }
      expect(
        _business(RouteNames.productListPath, staffOrModerator: true),
        isNull,
      );
    });

    test('the locked screen bounces them to /home', () {
      expect(
        subscriptionLockRedirect(
          location: RouteNames.subscriptionLockedPath,
          isBusinessAccount: false,
          isStaffOrModerator: false,
          locked: true,
          resolved: true,
        ),
        RouteNames.homePath,
      );
      expect(
        _business(RouteNames.subscriptionLockedPath, staffOrModerator: true),
        RouteNames.homePath,
      );
    });
  });
}
