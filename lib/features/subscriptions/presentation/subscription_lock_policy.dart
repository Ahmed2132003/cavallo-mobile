import '../../../routing/route_names.dart';

/// '/business-console/subscription' — covers plans and (FL-03) payment
/// screens living under the same section.
final String _subscriptionSection = RouteNames.subscriptionPlansPath.substring(
  0,
  RouteNames.subscriptionPlansPath.lastIndexOf('/'),
);

/// Extra locations reachable while locked (settings, language, ...).
/// Filled once those route paths are confirmed.
// Reachable while locked: settings + language (profile hub and its
// `/profile/edit` child) and the plans screen. Nothing else.
const List<String> kSubscriptionLockExtraAllowedPrefixes = <String>[
  RouteNames.profilePath,
  RouteNames.subscriptionPlansPath,
];

bool _matches(String location, String prefix) =>
    location == prefix || location.startsWith('$prefix/');

bool isSubscriptionLockExempt(String location) {
  if (location == RouteNames.subscriptionLockedPath) return true;
  if (_matches(location, _subscriptionSection)) return true;
  return kSubscriptionLockExtraAllowedPrefixes.any(
    (p) => _matches(location, p),
  );
}

/// Pure decision for the router's lock gate. Customers and moderators/staff
/// are never locked; they are only kept off the locked screen.
String? subscriptionLockRedirect({
  required String location,
  required bool isBusinessAccount,
  required bool isStaffOrModerator,
  required bool locked,
  required bool resolved,
}) {
  final bool onLockedScreen = location == RouteNames.subscriptionLockedPath;
  if (!isBusinessAccount || isStaffOrModerator) {
    return onLockedScreen ? RouteNames.homePath : null;
  }
  if (locked) {
    return isSubscriptionLockExempt(location)
        ? null
        : RouteNames.subscriptionLockedPath;
  }
  // Only leave the locked screen once the state is actually resolved as
  // unlocked, otherwise a loading state would bounce back and forth.
  if (onLockedScreen && resolved) return RouteNames.businessConsolePath;
  return null;
}
