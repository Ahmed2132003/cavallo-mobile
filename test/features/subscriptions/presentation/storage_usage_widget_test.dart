import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/features/subscriptions/domain/subscription_entities.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/providers/subscription_providers.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/storage_usage_widget.dart';
import 'package:social_commerce_app/l10n/app_localizations.dart';

const int _mb = 1024 * 1024;
const int _gb = 1024 * _mb;

SubscriptionStateEntity _sub({int? quota, int? used}) =>
    SubscriptionStateEntity(
      status: 'active',
      state: 'active',
      isFeatured: false,
      locked: false,
      quotaBytes: quota,
      usedBytes: used,
    );

Widget _app(
  SubscriptionStateEntity? sub, {
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    overrides: [mySubscriptionProvider.overrideWith((ref) async => sub)],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: StorageUsageWidget()),
    ),
  );
}

void main() {
  testWidgets('shows used/quota label and progress ratio', (tester) async {
    await tester.pumpWidget(_app(_sub(quota: 5 * _gb, used: 512 * _mb)));
    await tester.pumpAndSettle();
    expect(find.text('512 MB of 5 GB used'), findsOneWidget);
    final LinearProgressIndicator bar = tester.widget(
      find.byKey(StorageUsageWidget.progressKey),
    );
    expect(bar.value, closeTo(0.1, 0.001));
    expect(find.byKey(StorageUsageWidget.fullKey), findsNothing);
  });

  testWidgets('full storage shows hint and 100% bar', (tester) async {
    await tester.pumpWidget(_app(_sub(quota: _gb, used: _gb + _mb)));
    await tester.pumpAndSettle();
    expect(find.byKey(StorageUsageWidget.fullKey), findsOneWidget);
    final LinearProgressIndicator bar = tester.widget(
      find.byKey(StorageUsageWidget.progressKey),
    );
    expect(bar.value, 1.0);
  });

  testWidgets('hidden when usage is unknown', (tester) async {
    await tester.pumpWidget(_app(_sub(quota: _gb)));
    await tester.pumpAndSettle();
    expect(find.byKey(StorageUsageWidget.containerKey), findsNothing);
  });

  testWidgets('no quota shows used-only label without bar', (tester) async {
    await tester.pumpWidget(_app(_sub(used: 512 * _mb)));
    await tester.pumpAndSettle();
    expect(find.text('512 MB used'), findsOneWidget);
    expect(find.byKey(StorageUsageWidget.progressKey), findsNothing);
  });

  testWidgets('renders in RTL (ar) without errors', (tester) async {
    await tester.pumpWidget(
      _app(_sub(quota: 5 * _gb, used: 512 * _mb), locale: const Locale('ar')),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      Directionality.of(
        tester.element(find.byKey(StorageUsageWidget.containerKey)),
      ),
      TextDirection.rtl,
    );
    expect(find.byKey(StorageUsageWidget.progressKey), findsOneWidget);
  });
}
