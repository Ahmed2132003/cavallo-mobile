import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:social_commerce_app/features/business_profile/data/business_profile_repository_impl.dart';
import 'package:social_commerce_app/features/business_profile/domain/business_profile_entity.dart';
import 'package:social_commerce_app/features/business_profile/domain/business_profile_repository.dart';
import 'package:social_commerce_app/features/business_profile/presentation/business_onboarding_screen.dart';
import 'package:social_commerce_app/features/categories/domain/category_entity.dart';
import 'package:social_commerce_app/features/categories/presentation/category_tree_provider.dart';
import 'package:social_commerce_app/routing/route_names.dart';

/// Hand-rolled fake (this project uses no mockito/mocktail).
class _FakeRepo implements BusinessProfileRepository {
  int createCalls = 0;
  int? lastCategoryId;

  @override
  Future<BusinessProfile?> fetchMyProfile() async => null;

  @override
  Future<BusinessProfile> createProfile({
    required String businessName,
    required BusinessType businessType,
    required String country,
    required String city,
    String? description,
    int? categoryId,
    String? phoneNumber,
  }) async {
    createCalls++;
    lastCategoryId = categoryId;
    return BusinessProfile(
      id: 1,
      businessName: businessName,
      businessType: businessType,
      country: country,
      city: city,
      isVerified: false,
    );
  }

  @override
  Future<BusinessProfile> updateProfile({
    String? businessName,
    BusinessType? businessType,
    String? country,
    String? city,
    Patchable<String> description = const Patchable.unset(),
    Patchable<int> categoryId = const Patchable.unset(),
    Patchable<String> phoneNumber = const Patchable.unset(),
  }) => throw UnimplementedError();
}

const _tree = <CategoryNode>[
  CategoryNode(
    id: 1,
    name: 'Electronics',
    slug: 'electronics',
    children: [CategoryNode(id: 11, name: 'Mobile Phones', slug: 'mobile')],
  ),
];

Widget _wrap(_FakeRepo repo) {
  final router = GoRouter(
    initialLocation: '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        name: 'businessOnboarding',
        builder: (context, state) => const BusinessOnboardingScreen(),
      ),
      GoRoute(
        path: RouteNames.homePath,
        name: RouteNames.home,
        builder: (context, state) => const Scaffold(body: Text('HOME')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      businessProfileRepositoryProvider.overrideWithValue(repo),
      categoryTreeProvider.overrideWith((ref) async => _tree),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

Future<void> _fill(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'Al Ananka Store');
  // Country is a picker now: TextFormField 1 is the city.
  await tester.enterText(find.byType(TextFormField).at(1), 'Cairo');
  final country = find.byKey(const Key('countryPicker_field'));
  await tester.ensureVisible(country);
  await tester.pumpAndSettle();
  await tester.tap(country);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('countryPicker_item_EG')));
  await tester.pumpAndSettle();
}

Future<void> _submit(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Complete profile'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Complete profile'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('picking a category sends its id on create', (tester) async {
    final repo = _FakeRepo();
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();
    await _fill(tester);

    final field = find.byKey(const Key('categoryPicker_field'));
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('categoryPicker_item_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('categoryPicker_item_11')));
    await tester.pumpAndSettle();
    expect(find.text('Mobile Phones'), findsOneWidget);

    await _submit(tester);
    expect(repo.createCalls, 1);
    expect(repo.lastCategoryId, 11);
  });

  testWidgets('the category stays optional: no pick sends null', (
    tester,
  ) async {
    final repo = _FakeRepo();
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();
    await _fill(tester);
    await _submit(tester);
    expect(repo.createCalls, 1);
    expect(repo.lastCategoryId, isNull);
  });
}
