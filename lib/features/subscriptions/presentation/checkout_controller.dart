import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_failure.dart';
import '../domain/subscription_entities.dart';
import '../domain/subscription_repository.dart';

/// Waits before each status request (60s of waiting in total).
const List<Duration> kCheckoutPollDelays = <Duration>[
  Duration.zero,
  Duration(seconds: 2),
  Duration(seconds: 3),
  Duration(seconds: 5),
  Duration(seconds: 8),
  Duration(seconds: 12),
  Duration(seconds: 15),
  Duration(seconds: 15),
];

const Duration kCheckoutRequestTimeout = Duration(seconds: 10);

typedef CheckoutLauncher = Future<bool> Function(Uri url);

/// External browser: leaving and returning shows up in the app lifecycle.
final Provider<CheckoutLauncher> checkoutLauncherProvider =
    Provider<CheckoutLauncher>(
      (Ref ref) =>
          (Uri url) => launchUrl(url, mode: LaunchMode.externalApplication),
    );

enum CheckoutPhase {
  starting,
  startFailed,
  awaitingPayment,
  checking,
  success,
  failed,
  pending,
}

/// Drives one checkout. The only source of truth for the result is
/// [SubscriptionRepository.getCheckoutStatus]; nothing coming back from the
/// payment page is read.
class CheckoutController extends ChangeNotifier {
  CheckoutController({
    required SubscriptionRepository repository,
    required CheckoutLauncher launcher,
    required this.planCode,
    this.gb,
    this.onPaid,
    this.pollDelays = kCheckoutPollDelays,
  }) : _repository = repository,
       _launcher = launcher;

  final SubscriptionRepository _repository;
  final CheckoutLauncher _launcher;
  final String planCode;
  final int? gb;
  final VoidCallback? onPaid;
  final List<Duration> pollDelays;

  CheckoutPhase _phase = CheckoutPhase.starting;
  CheckoutResult? _checkout;
  Object? _error;
  bool _launchFailed = false;
  bool _starting = false;
  bool _polling = false;
  bool _disposed = false;
  Timer? _timer;
  Completer<void>? _waiting;

  CheckoutPhase get phase => _phase;
  CheckoutResult? get checkout => _checkout;

  /// Last start or status error; null after a successful request.
  Object? get error => _error;
  bool get launchFailed => _launchFailed;

  /// Creates a NEW payment and opens it. Used first and after a failure.
  Future<void> start() async {
    if (_starting || _polling) return;
    _starting = true;
    _checkout = null;
    _error = null;
    _launchFailed = false;
    _emit(CheckoutPhase.starting);
    try {
      final CheckoutResult result = await _repository.startCheckout(
        plan: planCode,
        gb: gb,
      );
      if (_disposed) return;
      if (Uri.tryParse(result.checkoutUrl)?.scheme != 'https') {
        // Developer-only text: localizedApiError maps UnknownFailure to a
        // localized message, so this string is never shown to the user.
        throw const UnknownFailure(message: '', code: 'invalid_checkout_url');
      }
      _checkout = result;
    } on Object catch (e) {
      _error = e;
      _emit(CheckoutPhase.startFailed);
      return;
    } finally {
      _starting = false;
    }
    await openPaymentPage();
  }

  /// Opens the SAME payment again (never creates a second one).
  Future<void> openPaymentPage() async {
    final CheckoutResult? current = _checkout;
    if (current == null || _disposed || _polling) return;
    _launchFailed = false;
    // Set before launching so a fast resume is not missed.
    _emit(CheckoutPhase.awaitingPayment);
    bool opened = false;
    try {
      opened = await _launcher(Uri.parse(current.checkoutUrl));
    } on Object {
      opened = false;
    }
    if (!opened && _phase == CheckoutPhase.awaitingPayment) {
      _launchFailed = true;
      _emit(CheckoutPhase.awaitingPayment);
    }
  }

  Future<void> onAppResumed() async {
    if (_phase == CheckoutPhase.awaitingPayment ||
        _phase == CheckoutPhase.pending) {
      await checkStatus();
    }
  }

  /// Polls with backoff until a terminal status or the schedule ends.
  Future<void> checkStatus() async {
    final CheckoutResult? current = _checkout;
    if (current == null || _polling || _disposed) return;
    if (_phase == CheckoutPhase.success || _phase == CheckoutPhase.failed) {
      return;
    }
    _polling = true;
    _error = null;
    _emit(CheckoutPhase.checking);
    try {
      for (final Duration delay in pollDelays) {
        if (delay > Duration.zero) await _wait(delay);
        if (_disposed) return;
        try {
          final CheckoutStatus result = await _repository
              .getCheckoutStatus(current.paymentId)
              .timeout(kCheckoutRequestTimeout);
          if (_disposed) return;
          _error = null;
          if (result.status == CheckoutPaymentStatus.completed) {
            onPaid?.call();
            _emit(CheckoutPhase.success);
            return;
          }
          if (result.status == CheckoutPaymentStatus.failed) {
            _emit(CheckoutPhase.failed);
            return;
          }
        } on Object catch (e) {
          // Network drop or timeout: keep trying within the schedule.
          _error = e;
        }
      }
      _emit(CheckoutPhase.pending);
    } finally {
      _polling = false;
    }
  }

  Future<void> _wait(Duration delay) {
    final Completer<void> completer = Completer<void>();
    _waiting = completer;
    _timer = Timer(delay, completer.complete);
    return completer.future;
  }

  void _emit(CheckoutPhase next) {
    if (_disposed) return;
    _phase = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    final Completer<void>? waiting = _waiting;
    if (waiting != null && !waiting.isCompleted) waiting.complete();
    super.dispose();
  }
}
