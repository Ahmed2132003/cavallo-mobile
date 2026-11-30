import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:social_commerce_app/core/network/paginated_response.dart';
import 'package:social_commerce_app/features/auth/domain/user_entity.dart';
import 'package:social_commerce_app/features/auth/presentation/session_provider.dart';
import 'package:social_commerce_app/features/business_profile/data/business_profile_public_repository.dart';
import 'package:social_commerce_app/features/business_profile/domain/business_profile_entity.dart';
import 'package:social_commerce_app/features/business_profile/domain/business_profile_public_repository.dart';
import 'package:social_commerce_app/features/business_profile/presentation/business_profile_provider.dart';
import 'package:social_commerce_app/features/products/data/product_repository_impl.dart';
import 'package:social_commerce_app/features/products/domain/product_entity.dart';
import 'package:social_commerce_app/features/products/domain/product_repository.dart';
import 'package:social_commerce_app/features/subscriptions/domain/subscription_entities.dart';
import 'package:social_commerce_app/features/subscriptions/domain/subscription_repository.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/providers/subscription_providers.dart';

const int kMb = 1024 * 1024;

const User kBusinessUser = User(
  id: 2,
  email: 'business@example.com',
  accountType: AccountType.business,
  isModerator: false,
  isStaff: false,
);

const BusinessProfile kBusinessProfile = BusinessProfile(
  id: 1,
  businessName: 'Ahmed Trading Co.',
  businessType: BusinessType.trader,
  country: 'Egypt',
  city: 'Cairo',
  isVerified: false,
);

class SubscriptionRequiredRejection implements Exception {
  const SubscriptionRequiredRejection();
}

/// Stateful fake server. FL-03 (Paymob) is not implemented, so the upgrade
/// is [fakeUpgrade] and nothing here touches checkout.
class FakeSubscriptionBackend implements SubscriptionRepository {
  FakeSubscriptionBackend({bool locked = false}) {
    if (locked) expireTrial();
  }

  String planCode = 'free';
  bool locked = false;
  int quotaBytes = 100 * kMb;
  int usedBytes = 90 * kMb;
  DateTime? purgeAt;

  /// Over the limit (or already locked) the server rejects and locks.
  void upload(int bytes) {
    if (locked) throw const SubscriptionRequiredRejection();
    if (usedBytes + bytes > quotaBytes) {
      expireTrial();
      throw const SubscriptionRequiredRejection();
    }
    usedBytes += bytes;
  }

  void expireTrial() {
    locked = true;
    purgeAt = DateTime.now().add(const Duration(days: 5));
  }

  void fakeUpgrade() {
    planCode = 'pro';
    locked = false;
    quotaBytes = 1024 * kMb;
    purgeAt = null;
  }

  @override
  Future<SubscriptionStateEntity?> getMySubscription() async {
    return SubscriptionStateEntity(
      status: locked ? 'expired' : 'active',
      state: locked ? 'locked' : 'active',
      isFeatured: false,
      locked: locked,
      plan: SubscriptionPlanRef(code: planCode),
      purgeAt: purgeAt,
      quotaBytes: quotaBytes,
      usedBytes: usedBytes,
    );
  }

  @override
  Future<List<PlanEntity>> getPlans() async => const <PlanEntity>[];
  @override
  Future<CustomQuote> getCustomQuote(num gb) => throw UnimplementedError();
  @override
  Future<CheckoutResult> startCheckout({required String plan, num? gb}) =>
      throw UnimplementedError();
  @override
  Future<CheckoutStatus> getCheckoutStatus(int paymentId) =>
      throw UnimplementedError();
}

class HarnessSessionNotifier extends SessionNotifier {
  HarnessSessionNotifier(this._value);
  final User? _value;
  @override
  Future<User?> build() async => _value;
}

class HarnessBusinessProfileNotifier extends BusinessProfileNotifier {
  HarnessBusinessProfileNotifier(this._value);
  final BusinessProfile? _value;
  @override
  Future<BusinessProfile?> build() async => _value;
}

class HarnessPublicProfileRepository
    implements BusinessProfilePublicRepository {
  @override
  Future<BusinessProfile?> fetchPublicProfile(int id) async => null;
}

/// Empty product list so the console's Products tab never hits the network.
class HarnessProductRepository implements ProductRepository {
  @override
  Future<PaginatedResponse<Product>> fetchOwnProducts() async =>
      const PaginatedResponse<Product>(results: [], next: null, previous: null);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// A signed-in, onboarded business account whose subscription comes from
/// [backend]. The real `mySubscriptionProvider` runs against the fake.
ProviderContainer buildBusinessContainer({
  required FakeSubscriptionBackend backend,
  User user = kBusinessUser,
}) {
  return ProviderContainer(
    retry: (int retryCount, Object error) => null,
    overrides: [
      sessionProvider.overrideWith(() => HarnessSessionNotifier(user)),
      businessProfileProvider.overrideWith(
        () => HarnessBusinessProfileNotifier(kBusinessProfile),
      ),
      businessProfilePublicRepositoryProvider.overrideWithValue(
        HarnessPublicProfileRepository(),
      ),
      productRepositoryProvider.overrideWithValue(HarnessProductRepository()),
      subscriptionRepositoryProvider.overrideWithValue(backend),
    ],
  );
}

/// Resolves everything the router's first redirect reads, keeping the
/// autoDispose subscription provider alive.
Future<void> primeBusinessContainer(ProviderContainer c) async {
  c.listen(mySubscriptionProvider, (prev, next) {});
  await c.read(sessionProvider.future);
  await c.read(businessProfileProvider.future);
  await c.read(mySubscriptionProvider.future);
}
