import 'package:flutter/foundation.dart';

/// Envelope code (compared case-insensitively) returned by the API when a
/// Business account's subscription is locked.
const String kSubscriptionRequiredCode = 'subscription_required';

/// Lets the network layer (no Riverpod `ref`) tell the router that the API
/// answered `subscription_required`. The router listenable consumes it.
class SubscriptionRequiredBus extends ChangeNotifier {
  SubscriptionRequiredBus._();
  static final SubscriptionRequiredBus instance = SubscriptionRequiredBus._();

  void signal() => notifyListeners();
}
