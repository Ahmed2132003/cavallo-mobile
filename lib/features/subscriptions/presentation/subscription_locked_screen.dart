import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n_context.dart';
import '../../../core/widgets/cavallo_app_bar.dart';
import '../../../routing/route_names.dart';
import '../../auth/presentation/session_provider.dart';
import 'providers/subscription_providers.dart';
import 'subscription_days.dart';

class SubscriptionLockedScreen extends ConsumerWidget {
  const SubscriptionLockedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    final s = ref.watch(mySubscriptionProvider).value;
    final DateTime now = ref.watch(subscriptionClockProvider)();
    final bool free = s != null && isFreePlan(s);
    final int? purgeDays = s != null && free ? daysUntil(s.purgeAt, now) : null;
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: CavalloAppBar(
          automaticallyImplyLeading: false,
          title: Text(l10n.subLockedTitle),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Icon(
                      Icons.lock_outline,
                      size: 64,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      free ? l10n.subLockedBodyTrial : l10n.subLockedBodyPaid,
                      key: const Key('subscription-locked-body'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                    if (free) ...<Widget>[
                      const SizedBox(height: 16),
                      Text(
                        purgeDays == null
                            ? l10n.subPurgeWarning
                            : l10n.subLockedPurgeCountdown(purgeDays),
                        key: const Key('subscription-locked-purge'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      key: const Key('subscription-locked-choose-plan'),
                      onPressed:
                          () => GoRouter.maybeOf(
                            context,
                          )?.pushNamed(RouteNames.subscriptionPlans),
                      child: Text(l10n.subChoosePlan),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      key: const Key('subscription-locked-logout'),
                      onPressed:
                          () => ref.read(sessionProvider.notifier).logout(),
                      child: Text(l10n.subLockedLogout),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
