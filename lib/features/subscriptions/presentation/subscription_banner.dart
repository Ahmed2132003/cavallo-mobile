import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n_context.dart';
import '../../../routing/route_names.dart';
import 'providers/subscription_providers.dart';
import 'subscription_days.dart';

class SubscriptionBanner extends ConsumerWidget {
  const SubscriptionBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = subscriptionBannerFor(
      ref.watch(mySubscriptionProvider).value,
      ref.watch(subscriptionClockProvider)(),
    );
    if (info == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool urgent = info.kind == SubscriptionBannerKind.trialUrgent;
    final Color bg = urgent ? scheme.errorContainer : scheme.tertiaryContainer;
    final Color fg =
        urgent ? scheme.onErrorContainer : scheme.onTertiaryContainer;
    final bool paid = info.kind == SubscriptionBannerKind.paidEnding;
    final String message =
        paid
            ? l10n.subBannerPaidEnding(info.days)
            : l10n.subBannerTrialEnding(info.days);
    return Container(
      key: Key('subscription-banner-${info.kind.name}'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            urgent ? Icons.warning_amber_rounded : Icons.schedule,
            color: fg,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(message, style: TextStyle(color: fg)),
                if (urgent)
                  Text(
                    l10n.subPurgeWarning,
                    key: const Key('subscription-banner-purge-note'),
                    style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                  ),
              ],
            ),
          ),
          TextButton(
            key: const Key('subscription-banner-action'),
            onPressed:
                () => GoRouter.maybeOf(
                  context,
                )?.pushNamed(RouteNames.subscriptionPlans),
            child: Text(paid ? l10n.plansRenew : l10n.subChoosePlan),
          ),
        ],
      ),
    );
  }
}
