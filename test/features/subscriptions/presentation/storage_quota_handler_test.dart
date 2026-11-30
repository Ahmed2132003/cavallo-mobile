import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:social_commerce_app/core/network/api_failure.dart';
import 'package:social_commerce_app/features/subscriptions/domain/storage_quota_error.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/storage_quota_handler.dart';
import 'package:social_commerce_app/l10n/app_localizations.dart';
import 'package:social_commerce_app/routing/route_names.dart';

Widget _app(StorageContentKind kind) {
  final GoRouter router = GoRouter(
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder:
            (_, __) => Scaffold(
              body: Builder(
                builder:
                    (ctx) => TextButton(
                      key: const Key('open'),
                      onPressed: () => showStorageQuotaDialog(ctx, kind: kind),
                      child: const Text('open'),
                    ),
              ),
            ),
      ),
      GoRoute(
        path: RouteNames.subscriptionPlansPath,
        name: RouteNames.subscriptionPlans,
        builder: (_, __) => const Scaffold(body: Text('plans-stub')),
      ),
      GoRoute(
        path: '/p-stub',
        name: RouteNames.productList,
        builder: (_, __) => const Scaffold(body: Text('products-stub')),
      ),
      GoRoute(
        path: '/c-stub',
        name: RouteNames.contentList,
        builder: (_, __) => const Scaffold(body: Text('content-stub')),
      ),
      GoRoute(
        path: '/s-stub',
        name: RouteNames.storyList,
        builder: (_, __) => const Scaffold(body: Text('stories-stub')),
      ),
    ],
  );
  return ProviderScope(
    child: MaterialApp.router(
      routerConfig: router,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
}

Future<void> _open(WidgetTester tester, StorageContentKind kind) async {
  await tester.pumpWidget(_app(kind));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('open')));
  await tester.pumpAndSettle();
}

void main() {
  test('isStorageQuotaExceeded detects the code in every wrapper', () {
    const ApiFailure lower = AuthFailure(
      message: 'full',
      code: 'storage_quota_exceeded',
    );
    const ApiFailure upper = UnknownFailure(
      message: 'full',
      code: 'STORAGE_QUOTA_EXCEEDED',
    );
    expect(isStorageQuotaExceeded(lower), isTrue);
    expect(isStorageQuotaExceeded(upper), isTrue);
    expect(
      isStorageQuotaExceeded(
        DioException(requestOptions: RequestOptions(path: '/'), error: lower),
      ),
      isTrue,
    );
    expect(
      isStorageQuotaExceeded(
        const AuthFailure(message: 'x', code: 'subscription_required'),
      ),
      isFalse,
    );
    expect(isStorageQuotaExceeded(null), isFalse);
    expect(isStorageQuotaExceeded(Exception('boom')), isFalse);
  });

  testWidgets('dialog shows title and both actions', (tester) async {
    await _open(tester, StorageContentKind.products);
    expect(find.byKey(StorageQuotaKeys.dialog), findsOneWidget);
    expect(find.text('Your storage is full'), findsOneWidget);
    expect(find.byKey(StorageQuotaKeys.upgrade), findsOneWidget);
    expect(find.byKey(StorageQuotaKeys.manage), findsOneWidget);
  });

  testWidgets('upgrade opens the plans route', (tester) async {
    await _open(tester, StorageContentKind.products);
    await tester.tap(find.byKey(StorageQuotaKeys.upgrade));
    await tester.pumpAndSettle();
    expect(find.text('plans-stub'), findsOneWidget);
  });

  testWidgets('manage goes to the products list', (tester) async {
    await _open(tester, StorageContentKind.products);
    await tester.tap(find.byKey(StorageQuotaKeys.manage));
    await tester.pumpAndSettle();
    expect(find.text('products-stub'), findsOneWidget);
  });

  testWidgets('manage goes to the stories list for stories', (tester) async {
    await _open(tester, StorageContentKind.stories);
    await tester.tap(find.byKey(StorageQuotaKeys.manage));
    await tester.pumpAndSettle();
    expect(find.text('stories-stub'), findsOneWidget);
  });
}
