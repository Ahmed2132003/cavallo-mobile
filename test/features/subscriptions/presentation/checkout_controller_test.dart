import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/core/network/api_failure.dart';
import 'package:social_commerce_app/features/subscriptions/domain/subscription_entities.dart';
import 'package:social_commerce_app/features/subscriptions/domain/subscription_repository.dart';
import 'package:social_commerce_app/features/subscriptions/presentation/checkout_controller.dart';

class _FakeRepository implements SubscriptionRepository {
  /// One entry per status call; the last one repeats. A non-status entry is
  /// thrown.
  List<Object> statuses = <Object>[CheckoutPaymentStatus.pending];
  String url = 'https://pay.example.test/1';
  Object? startError;
  int startCalls = 0;
  int statusCalls = 0;
  String? lastPlan;
  num? lastGb;

  @override
  Future<CheckoutResult> startCheckout({required String plan, num? gb}) async {
    startCalls++;
    lastPlan = plan;
    lastGb = gb;
    final Object? error = startError;
    if (error != null) throw error;
    return CheckoutResult(
      paymentId: startCalls,
      checkoutUrl: url,
      amountEgp: '100.00',
    );
  }

  @override
  Future<CheckoutStatus> getCheckoutStatus(int paymentId) async {
    final int i =
        statusCalls < statuses.length ? statusCalls : statuses.length - 1;
    statusCalls++;
    final Object next = statuses[i];
    if (next is! CheckoutPaymentStatus) throw next;
    return CheckoutStatus(
      paymentId: paymentId,
      status: next,
      plan: 'pro',
      gb: null,
      amountEgp: '100.00',
    );
  }

  @override
  Future<List<PlanEntity>> getPlans() => throw UnimplementedError();
  @override
  Future<SubscriptionStateEntity?> getMySubscription() =>
      throw UnimplementedError();
  @override
  Future<CustomQuote> getCustomQuote(num gb) => throw UnimplementedError();
}

const List<Duration> _delays = <Duration>[
  Duration.zero,
  Duration(seconds: 1),
  Duration(seconds: 2),
];

void main() {
  late _FakeRepository repo;
  late List<Uri> opened;
  late int paidCalls;
  late bool launchResult;

  setUp(() {
    repo = _FakeRepository();
    opened = <Uri>[];
    paidCalls = 0;
    launchResult = true;
  });

  CheckoutController build({int? gb}) {
    final CheckoutController controller = CheckoutController(
      repository: repo,
      launcher: (Uri url) async {
        opened.add(url);
        return launchResult;
      },
      planCode: 'pro',
      gb: gb,
      onPaid: () => paidCalls++,
      pollDelays: _delays,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  testWidgets('start opens the page and does not poll yet', (tester) async {
    final CheckoutController c = build(gb: 20);
    await c.start();

    expect(c.phase, CheckoutPhase.awaitingPayment);
    expect(opened, <Uri>[Uri.parse(repo.url)]);
    expect(repo.lastPlan, 'pro');
    expect(repo.lastGb, 20);
    expect(repo.statusCalls, 0);
  });

  testWidgets('completed status is success and notifies once', (tester) async {
    repo.statuses = <Object>[CheckoutPaymentStatus.completed];
    final CheckoutController c = build();
    await c.start();
    await c.checkStatus();
    await c.checkStatus();

    expect(c.phase, CheckoutPhase.success);
    expect(paidCalls, 1);
    expect(repo.statusCalls, 1);
  });

  testWidgets('failed status, then retry creates a new payment', (
    tester,
  ) async {
    repo.statuses = <Object>[CheckoutPaymentStatus.failed];
    final CheckoutController c = build();
    await c.start();
    await c.checkStatus();

    expect(c.phase, CheckoutPhase.failed);
    expect(paidCalls, 0);

    await c.start();
    expect(c.phase, CheckoutPhase.awaitingPayment);
    expect(c.checkout?.paymentId, 2);
  });

  testWidgets('pending then completed becomes success', (tester) async {
    repo.statuses = <Object>[
      CheckoutPaymentStatus.pending,
      CheckoutPaymentStatus.completed,
    ];
    final CheckoutController c = build();
    await c.start();
    unawaited(c.checkStatus());
    await tester.pump();
    expect(c.phase, CheckoutPhase.checking);

    await tester.pump(const Duration(seconds: 1));
    expect(c.phase, CheckoutPhase.success);
    expect(repo.statusCalls, 2);
    expect(paidCalls, 1);
  });

  testWidgets('timeout ends as pending; manual refresh can succeed', (
    tester,
  ) async {
    final CheckoutController c = build();
    await c.start();
    unawaited(c.checkStatus());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));

    expect(c.phase, CheckoutPhase.pending);
    expect(repo.statusCalls, _delays.length);
    await tester.pump(const Duration(minutes: 1));
    expect(repo.statusCalls, _delays.length);

    repo.statuses = <Object>[CheckoutPaymentStatus.completed];
    await c.checkStatus();
    expect(c.phase, CheckoutPhase.success);
    expect(repo.startCalls, 1);
  });

  testWidgets('unknown status is never treated as paid', (tester) async {
    repo.statuses = <Object>[CheckoutPaymentStatus.unknown];
    final CheckoutController c = build();
    await c.start();
    unawaited(c.checkStatus());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));

    expect(c.phase, CheckoutPhase.pending);
    expect(paidCalls, 0);
  });

  testWidgets('a network drop while polling is retried', (tester) async {
    repo.statuses = <Object>[
      const UnknownFailure(message: 'offline'),
      CheckoutPaymentStatus.completed,
    ];
    final CheckoutController c = build();
    await c.start();
    unawaited(c.checkStatus());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(c.phase, CheckoutPhase.success);
    expect(c.error, isNull);
  });

  testWidgets('offline for the whole schedule keeps the error', (tester) async {
    repo.statuses = <Object>[const UnknownFailure(message: 'offline')];
    final CheckoutController c = build();
    await c.start();
    unawaited(c.checkStatus());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));

    expect(c.phase, CheckoutPhase.pending);
    expect(c.error, isA<UnknownFailure>());
  });

  testWidgets('app resume starts checking', (tester) async {
    repo.statuses = <Object>[CheckoutPaymentStatus.completed];
    final CheckoutController c = build();
    await c.start();
    await c.onAppResumed();

    expect(c.phase, CheckoutPhase.success);
  });

  testWidgets('a second check while polling is ignored', (tester) async {
    final CheckoutController c = build();
    await c.start();
    unawaited(c.checkStatus());
    await tester.pump();
    await c.checkStatus();
    await c.onAppResumed();

    expect(repo.statusCalls, 1);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('start failure can be retried', (tester) async {
    repo.startError = const UnknownFailure(message: 'offline');
    final CheckoutController c = build();
    await c.start();

    expect(c.phase, CheckoutPhase.startFailed);
    expect(opened, isEmpty);

    repo.startError = null;
    await c.start();
    expect(c.phase, CheckoutPhase.awaitingPayment);
  });

  testWidgets('a non-https URL is never opened', (tester) async {
    repo.url = 'http://pay.example.test/1';
    final CheckoutController c = build();
    await c.start();

    expect(c.phase, CheckoutPhase.startFailed);
    expect(opened, isEmpty);
  });

  testWidgets('launch failure can reopen the same payment', (tester) async {
    launchResult = false;
    final CheckoutController c = build();
    await c.start();
    expect(c.launchFailed, isTrue);

    launchResult = true;
    await c.openPaymentPage();
    expect(c.launchFailed, isFalse);
    expect(opened.length, 2);
    expect(repo.startCalls, 1);
  });

  testWidgets('dispose while waiting stops polling', (tester) async {
    final CheckoutController c = CheckoutController(
      repository: repo,
      launcher: (Uri url) async => true,
      planCode: 'pro',
      pollDelays: _delays,
    );
    await c.start();
    unawaited(c.checkStatus());
    await tester.pump();
    c.dispose();
    await tester.pump(const Duration(minutes: 1));

    expect(repo.statusCalls, 1);
  });
}
