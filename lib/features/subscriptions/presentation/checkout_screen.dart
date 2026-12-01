import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/error_messages.dart';
import '../../../core/l10n/formatters.dart';
import '../../../core/l10n/l10n_context.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/cavallo_app_bar.dart';
import '../../../l10n/app_localizations.dart';
import 'checkout_controller.dart';
import 'plans_screen.dart';
import 'providers/subscription_providers.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({
    super.key,
    required this.selection,
    required this.onDone,
  });

  final PlanSelection selection;

  /// Called after a confirmed payment when the user continues to the app.
  final VoidCallback onDone;

  static const Key progressKey = Key('checkout-progress');
  static const Key checkKey = Key('checkout-check');
  static const Key reopenKey = Key('checkout-reopen');
  static const Key retryKey = Key('checkout-retry');
  static const Key continueKey = Key('checkout-continue');

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  late final CheckoutController _controller;
  late final AppLifecycleListener _lifecycle;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _controller = CheckoutController(
      repository: ref.read(subscriptionRepositoryProvider),
      launcher: ref.read(checkoutLauncherProvider),
      planCode: widget.selection.planCode,
      gb: widget.selection.gb,
      onPaid: () => ref.invalidate(mySubscriptionProvider),
    );
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.invalidate(mySubscriptionProvider);
        unawaited(_controller.onAppResumed());
      },
    );
    unawaited(_controller.start());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    // Wait for the fresh state so the lock gate does not see a stale one.
    try {
      await ref
          .read(mySubscriptionProvider.future)
          .timeout(kCheckoutRequestTimeout);
    } on Object {
      // The payment is confirmed; the app refreshes the state again later.
    }
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the autoDispose provider alive while paying.
    ref.watch(mySubscriptionProvider);
    final AppLocalizations l10n = context.l10n;
    return PopScope(
      // Leaving mid-payment: the server may still have activated the plan.
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) ref.invalidate(mySubscriptionProvider);
      },
      child: Scaffold(
        appBar: CavalloAppBar(title: Text(l10n.subCheckoutTitle)),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ListenableBuilder(
              listenable: _controller,
              builder: (BuildContext context, Widget? child) => _body(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Object? error = _controller.error;
    final String? amount = _controller.checkout?.amountEgp;

    return switch (_controller.phase) {
      CheckoutPhase.starting => _progress(l10n.subCheckoutStarting),
      CheckoutPhase.checking => _progress(l10n.subCheckoutChecking),
      CheckoutPhase.startFailed => _message(
        icon: Icons.error_outline,
        title: l10n.subCheckoutStartFailedTitle,
        body: error == null ? null : localizedApiError(l10n, error),
        actions: <Widget>[
          AppButton(
            key: CheckoutScreen.retryKey,
            label: l10n.commonRetry,
            onPressed: () => unawaited(_controller.start()),
          ),
        ],
      ),
      CheckoutPhase.awaitingPayment => _message(
        icon: Icons.open_in_browser,
        title:
            amount == null
                ? l10n.subCheckoutTitle
                : AppFormatters.of(context).price(amount, 'egp'),
        body:
            _controller.launchFailed
                ? l10n.subCheckoutOpenFailed
                : l10n.subCheckoutAwaitingBody,
        actions: <Widget>[
          AppButton(
            key: CheckoutScreen.checkKey,
            label: l10n.subCheckoutCheckNow,
            onPressed: () => unawaited(_controller.checkStatus()),
          ),
          _reopenButton(l10n),
        ],
      ),
      CheckoutPhase.pending => _message(
        icon: Icons.hourglass_top,
        title: l10n.subCheckoutPendingTitle,
        body:
            error == null
                ? l10n.subCheckoutPendingBody
                : localizedApiError(l10n, error),
        actions: <Widget>[
          AppButton(
            key: CheckoutScreen.checkKey,
            label: l10n.subCheckoutRefresh,
            onPressed: () => unawaited(_controller.checkStatus()),
          ),
          _reopenButton(l10n),
        ],
      ),
      CheckoutPhase.failed => _message(
        icon: Icons.cancel_outlined,
        title: l10n.subCheckoutFailedTitle,
        body: l10n.subCheckoutFailedBody,
        actions: <Widget>[
          AppButton(
            key: CheckoutScreen.retryKey,
            label: l10n.commonRetry,
            onPressed: () => unawaited(_controller.start()),
          ),
        ],
      ),
      CheckoutPhase.success => _message(
        icon: Icons.check_circle_outline,
        title: l10n.subCheckoutSuccessTitle,
        body: l10n.subCheckoutSuccessBody,
        actions: <Widget>[
          AppButton(
            key: CheckoutScreen.continueKey,
            label: l10n.subCheckoutContinue,
            onPressed: _leaving ? null : () => unawaited(_continue()),
          ),
        ],
      ),
    };
  }

  Widget _reopenButton(AppLocalizations l10n) {
    return AppButton(
      key: CheckoutScreen.reopenKey,
      label: l10n.subCheckoutReopen,
      variant: AppButtonVariant.outlined,
      onPressed: () => unawaited(_controller.openPaymentPage()),
    );
  }

  Widget _progress(String text) {
    return Column(
      key: CheckoutScreen.progressKey,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const CircularProgressIndicator(),
        const SizedBox(height: 16),
        Text(text, textAlign: TextAlign.center),
      ],
    );
  }

  Widget _message({
    required IconData icon,
    required String title,
    required List<Widget> actions,
    String? body,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Icon(icon, size: 56),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        if (body != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(body, textAlign: TextAlign.center),
        ],
        for (final Widget action in actions) ...<Widget>[
          const SizedBox(height: 12),
          action,
        ],
      ],
    );
  }
}
