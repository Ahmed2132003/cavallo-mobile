import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/formatters.dart';
import '../../../core/l10n/l10n_context.dart';
import '../domain/subscription_entities.dart';
import 'providers/subscription_providers.dart';

class StorageUsageWidget extends ConsumerWidget {
  const StorageUsageWidget({super.key, this.compact = false});

  final bool compact;

  static const Key containerKey = Key('storage-usage');
  static const Key progressKey = Key('storage-usage-progress');
  static const Key labelKey = Key('storage-usage-label');
  static const Key fullKey = Key('storage-usage-full');

  static const double _warnRatio = 0.9;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SubscriptionStateEntity? sub =
        ref.watch(mySubscriptionProvider).value;
    final int? used = sub?.usedBytes;
    if (sub == null || used == null) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final AppFormatters formatters = AppFormatters(l10n);
    final int quota = sub.quotaBytes ?? 0;
    final bool hasQuota = quota > 0;
    final double ratio =
        hasQuota ? (used / quota).clamp(0.0, 1.0).toDouble() : 0.0;
    final bool full = hasQuota && used >= quota;
    final Color barColor = ratio >= _warnRatio ? scheme.error : scheme.primary;
    final String label =
        hasQuota
            ? l10n.storageUsageLabel(
              formatters.storageSize(used),
              formatters.storageSize(quota),
            )
            : l10n.storageUsageUsedOnly(formatters.storageSize(used));
    return Padding(
      key: containerKey,
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 4 : 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.storageUsageTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelLarge,
                ),
              ),
              Flexible(
                child: Text(
                  label,
                  key: labelKey,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          if (hasQuota) ...<Widget>[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                key: progressKey,
                value: ratio,
                minHeight: 8,
                color: barColor,
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),
          ],
          if (full) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              l10n.storageUsageFullHint,
              key: fullKey,
              style: text.labelMedium?.copyWith(color: scheme.error),
            ),
          ],
        ],
      ),
    );
  }
}
