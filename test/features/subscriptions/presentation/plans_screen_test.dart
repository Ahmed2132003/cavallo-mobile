import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/core/network/api_failure.dart';
import 'package:social_commerce_app/core/theme/app_theme.dart';
import 'package:social_commerce_app/core/widgets/app_button.dart';
import 'package:social_commerce_app/core/widgets/featured_badge.dart';
import 'package:social_commerce_app/features/subscriptions/domain/subscription_entities.dart';
import 'package:social_commerce_app/features/subscriptions/domain/subscription_repository.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/plans_screen.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/providers/subscription_providers.dart';
import 'package:social_commerce_app/l10n/app_localizations.dart';

/// Part FL-02: plans screen. ASCII only; Arabic text comes from the generated
/// localizations. Prices are server values from a fake repository.

const int _gb = 1073741824;

PlanEntity _plan(
  int id,
  String code, {
  String? price,
  int? gbs,
  bool featured = false,
  bool custom = false,
}) => PlanEntity(
  id: id,
  code: code,
  name: code,
  nameAr: code,
  nameEn: code,
  priceEgp: price,
  storageBytes: gbs == null ? null : gbs * _gb,
  isFeatured: featured,
  trialDays: 0,
  isCustom: custom,
  sortOrder: id,
);

final List<PlanEntity> _plans = <PlanEntity>[
  _plan(1, 'free', price: '0.00', gbs: 1),
  _plan(2, 'pro', price: '99.00', gbs: 5),
  _plan(3, 'max', price: '199.00', gbs: 10),
  _plan(4, 'ultra', price: '399.00', gbs: 12, featured: true),
  _plan(5, 'infinity', featured: true, custom: true),
];

SubscriptionStateEntity _sub({
  String code = 'pro',
  int? quotaGb,
  int? usedGb,
  int? daysLeft,
  SubscriptionPlanRef? pending,
}) => SubscriptionStateEntity(
  status: 'active',
  state: 'active',
  isFeatured: false,
  locked: false,
  plan: SubscriptionPlanRef(code: code),
  daysLeft: daysLeft,
  quotaBytes: quotaGb == null ? null : quotaGb * _gb,
  usedBytes: usedGb == null ? null : usedGb * _gb,
  pendingPlan: pending,
);

class _FakeRepo implements SubscriptionRepository {
  _FakeRepo({this.sub, this.plansError, this.quoteError, this.plansGate});

  SubscriptionStateEntity? sub;
  Object? plansError;
  Object? quoteError;
  Completer<void>? plansGate;
  final List<num> quoteCalls = <num>[];

  @override
  Future<List<PlanEntity>> getPlans() async {
    await plansGate?.future;
    if (plansError != null) throw plansError!;
    return _plans;
  }

  @override
  Future<SubscriptionStateEntity?> getMySubscription() async => sub;

  @override
  Future<CustomQuote> getCustomQuote(num gb) async {
    quoteCalls.add(gb);
    if (quoteError != null) throw quoteError!;
    return CustomQuote(
      gb: gb.toStringAsFixed(2),
      priceEgp: '${gb * 10}.00',
      quotaBytes: gb.toInt() * _gb,
      isFeatured: true,
    );
  }

  @override
  Future<CheckoutResult> startCheckout({required String plan, num? gb}) =>
      throw UnimplementedError();

  @override
  Future<CheckoutStatus> getCheckoutStatus(int paymentId) =>
      throw UnimplementedError();
}

Future<void> _pump(
  WidgetTester tester,
  _FakeRepo repo, {
  Locale locale = const Locale('en'),
  ThemeData? theme,
  void Function(PlanSelection)? onSubscribe,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(900, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [subscriptionRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        locale: locale,
        theme: theme ?? AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PlansScreen(onSubscribe: onSubscribe),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

final AppLocalizations _en = lookupAppLocalizations(const Locale('en'));

Finder _in(Key card, Finder what) =>
    find.descendant(of: find.byKey(card), matching: what);

bool _disabled(WidgetTester tester, String code) =>
    tester
        .widget<AppButton>(find.byKey(PlansScreen.subscribeKey(code)))
        .onPressed ==
    null;

void main() {
  group('FL-02 plans screen: catalog', () {
    testWidgets('shows the four paid plans and not Free', (tester) async {
      await _pump(tester, _FakeRepo());
      for (final String c in <String>['pro', 'max', 'ultra', 'infinity']) {
        expect(find.byKey(PlansScreen.cardKey(c)), findsOneWidget, reason: c);
      }
      expect(find.byKey(PlansScreen.cardKey('free')), findsNothing);
      expect(find.text('99 EGP'), findsOneWidget);
      expect(find.text(_en.plansStorage('5')), findsOneWidget);
    });

    testWidgets('Featured badge only on Ultra and Infinity', (tester) async {
      await _pump(tester, _FakeRepo());
      expect(
        _in(PlansScreen.cardKey('ultra'), find.byType(FeaturedBadge)),
        findsOneWidget,
      );
      expect(
        _in(PlansScreen.cardKey('infinity'), find.byType(FeaturedBadge)),
        findsOneWidget,
      );
      expect(
        _in(PlansScreen.cardKey('pro'), find.byType(FeaturedBadge)),
        findsNothing,
      );
      expect(
        _in(PlansScreen.cardKey('max'), find.byType(FeaturedBadge)),
        findsNothing,
      );
    });

    testWidgets('marks the current plan only', (tester) async {
      await _pump(tester, _FakeRepo(sub: _sub(quotaGb: 5, usedGb: 1)));
      expect(
        _in(
          PlansScreen.cardKey('pro'),
          find.byKey(PlansScreen.currentBadgeKey),
        ),
        findsOneWidget,
      );
      expect(
        _in(
          PlansScreen.cardKey('max'),
          find.byKey(PlansScreen.currentBadgeKey),
        ),
        findsNothing,
      );
      expect(
        _in(PlansScreen.subscribeKey('pro'), find.text(_en.plansRenew)),
        findsOneWidget,
      );
    });

    testWidgets('Free plan shows the days left banner', (tester) async {
      await _pump(
        tester,
        _FakeRepo(sub: _sub(code: 'free', quotaGb: 1, usedGb: 0, daysLeft: 5)),
      );
      expect(find.byKey(PlansScreen.trialBannerKey), findsOneWidget);
      expect(find.text(_en.plansTrialDaysLeft(5)), findsOneWidget);
    });

    testWidgets('no banner when the plan is paid', (tester) async {
      await _pump(tester, _FakeRepo(sub: _sub(quotaGb: 5, usedGb: 1)));
      expect(find.byKey(PlansScreen.trialBannerKey), findsNothing);
    });
  });

  group('FL-02 plans screen: loading and errors', () {
    testWidgets('loading then data', (tester) async {
      final Completer<void> gate = Completer<void>();
      await _pump(tester, _FakeRepo(plansGate: gate), settle: false);
      expect(find.byKey(PlansScreen.loadingKey), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(PlansScreen.cardKey('pro')), findsOneWidget);
    });

    testWidgets('plans error shows a localized message and Retry works', (
      tester,
    ) async {
      final _FakeRepo repo = _FakeRepo(
        plansError: const NetworkFailure(
          message: 'x',
          code: ApiErrorCodes.networkError,
        ),
      );
      await _pump(tester, repo);
      expect(find.text(_en.errorNetwork), findsOneWidget);

      repo.plansError = null;
      await tester.tap(find.text(_en.commonRetry));
      await tester.pumpAndSettle();
      expect(find.byKey(PlansScreen.cardKey('pro')), findsOneWidget);
    });

    testWidgets('quote error is shown in the Infinity card and Retry works', (
      tester,
    ) async {
      final _FakeRepo repo = _FakeRepo(
        quoteError: const NetworkFailure(
          message: 'x',
          code: ApiErrorCodes.networkError,
        ),
      );
      await _pump(tester, repo);
      expect(find.byKey(PlansScreen.quoteErrorKey), findsOneWidget);
      expect(_disabled(tester, 'infinity'), isTrue);

      repo.quoteError = null;
      await tester.tap(find.text(_en.commonRetry));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('130 EGP'), findsOneWidget);
      expect(find.byKey(PlansScreen.quoteErrorKey), findsNothing);
    });
  });

  group('FL-02 plans screen: Infinity quote', () {
    testWidgets('asks the server for 13 GB and shows its price', (
      tester,
    ) async {
      final _FakeRepo repo = _FakeRepo();
      await _pump(tester, repo);
      expect(repo.quoteCalls, <num>[13]);
      expect(find.text('130 EGP'), findsOneWidget);
    });

    testWidgets('price follows the typed GB and never shows a stale price', (
      tester,
    ) async {
      final _FakeRepo repo = _FakeRepo();
      await _pump(tester, repo);

      await tester.enterText(find.byKey(PlansScreen.gbFieldKey), '20');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('130 EGP'), findsNothing);
      expect(find.byKey(PlansScreen.quoteLoadingKey), findsOneWidget);
      expect(_disabled(tester, 'infinity'), isTrue);

      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('200 EGP'), findsOneWidget);
      expect(repo.quoteCalls, <num>[13, 20]);
    });

    testWidgets('the slider updates the field and the price', (tester) async {
      final _FakeRepo repo = _FakeRepo();
      await _pump(tester, repo);

      tester.widget<Slider>(find.byKey(PlansScreen.gbSliderKey)).onChanged!(30);
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('300 EGP'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(PlansScreen.gbFieldKey))
            .controller!
            .text,
        '30',
      );
    });

    testWidgets('rapid changes send a single request (debounce)', (
      tester,
    ) async {
      final _FakeRepo repo = _FakeRepo();
      await _pump(tester, repo);

      for (final String v in <String>['20', '21', '22']) {
        await tester.enterText(find.byKey(PlansScreen.gbFieldKey), v);
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(milliseconds: 500));

      expect(repo.quoteCalls, <num>[13, 22]);
      expect(find.text('220 EGP'), findsOneWidget);
    });

    testWidgets('out-of-range input: message, no request, no price', (
      tester,
    ) async {
      final _FakeRepo repo = _FakeRepo();
      await _pump(tester, repo);

      for (final String v in <String>['5', '501', '']) {
        await tester.enterText(find.byKey(PlansScreen.gbFieldKey), v);
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text(_en.plansGbRange(13, 500)), findsOneWidget, reason: v);
        expect(find.byKey(PlansScreen.quotePriceKey), findsNothing);
        expect(_disabled(tester, 'infinity'), isTrue);
      }
      expect(repo.quoteCalls, <num>[13]);
    });
  });

  group('FL-02 plans screen: subscribe and downgrade', () {
    testWidgets('subscribe hands the choice to the callback', (tester) async {
      final List<PlanSelection> picked = <PlanSelection>[];
      await _pump(tester, _FakeRepo(), onSubscribe: picked.add);

      await tester.tap(find.byKey(PlansScreen.subscribeKey('pro')));
      await tester.tap(find.byKey(PlansScreen.subscribeKey('infinity')));

      expect(picked.map((s) => s.planCode), <String>['pro', 'infinity']);
      expect(picked.first.gb, isNull);
      expect(picked.last.gb, 13);
    });

    testWidgets('without a callback every subscribe button is disabled', (
      tester,
    ) async {
      await _pump(tester, _FakeRepo());
      for (final String c in <String>['pro', 'max', 'ultra', 'infinity']) {
        expect(_disabled(tester, c), isTrue, reason: c);
      }
    });

    testWidgets('downgrade below current usage is blocked with the message', (
      tester,
    ) async {
      await _pump(
        tester,
        _FakeRepo(sub: _sub(code: 'ultra', quotaGb: 12, usedGb: 8)),
        onSubscribe: (_) {},
      );
      expect(find.byKey(PlansScreen.blockedKey('pro')), findsOneWidget);
      expect(find.text(_en.errorDowngradeBlockedUsage), findsOneWidget);
      expect(_disabled(tester, 'pro'), isTrue);
      expect(find.byKey(PlansScreen.blockedKey('max')), findsNothing);
      expect(_disabled(tester, 'max'), isFalse);
      expect(_disabled(tester, 'ultra'), isFalse);
    });

    testWidgets('a pending downgrade blocks any further downgrade', (
      tester,
    ) async {
      await _pump(
        tester,
        _FakeRepo(
          sub: _sub(
            code: 'ultra',
            quotaGb: 12,
            usedGb: 1,
            pending: const SubscriptionPlanRef(code: 'pro'),
          ),
        ),
        onSubscribe: (_) {},
      );
      expect(find.text(_en.errorDowngradeAlreadyPending), findsNWidgets(2));
      expect(_disabled(tester, 'pro'), isTrue);
      expect(_disabled(tester, 'max'), isTrue);
    });
  });

  group('FL-02 plans screen: RTL and dark', () {
    testWidgets('Arabic is right-to-left and localized', (tester) async {
      await _pump(tester, _FakeRepo(), locale: const Locale('ar'));
      final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
      expect(
        Directionality.of(tester.element(find.byType(PlansScreen))),
        TextDirection.rtl,
      );
      expect(find.text(ar.plansTitle), findsWidgets);
      expect(find.text(ar.plansGbFieldLabel), findsOneWidget);
    });

    testWidgets('dark theme renders without errors', (tester) async {
      await _pump(tester, _FakeRepo(), theme: AppTheme.dark);
      expect(tester.takeException(), isNull);
      expect(find.byKey(PlansScreen.cardKey('infinity')), findsOneWidget);
    });
  });
}
