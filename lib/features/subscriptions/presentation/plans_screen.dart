import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/error_messages.dart';
import '../../../core/l10n/formatters.dart';
import '../../../core/l10n/l10n_context.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/cavallo_app_bar.dart';
import '../../../core/widgets/featured_badge.dart';
import '../../../l10n/app_localizations.dart';
import '../../legal/presentation/legal_links.dart';
import '../domain/subscription_entities.dart';
import 'providers/subscription_providers.dart';
import 'storage_usage_widget.dart';

/// Part FL-02 — subscription plans screen (no payment: FL-03 owns checkout).
///
/// Prices always come from the server: the plan catalog (`plansProvider`) for
/// fixed plans and `getCustomQuote` for Infinity. Nothing is computed locally.

/// Infinity limits (backend BE-03). The server stays the authority.
const int kInfinityMinGb = 13;
const int kInfinityMaxGb = 500;
const Duration kQuoteDebounce = Duration(milliseconds: 400);

/// Display only. ASSUMPTION: storage is stored in binary GB (GiB).
const int _bytesPerGb = 1024 * 1024 * 1024;

/// What the user chose; handed to `onSubscribe` (FL-03 starts the checkout).
class PlanSelection {
  const PlanSelection({required this.planCode, this.gb});

  final String planCode;

  /// Only for `infinity`.
  final int? gb;
}

enum _Block { none, usage, pending }

/// Mirrors the server rules: a downgrade is blocked when a change is already
/// pending, or when current usage exceeds the target plan's storage.
_Block _blockFor(SubscriptionStateEntity? sub, int? targetBytes) {
  final int? quota = sub?.quotaBytes;
  if (sub == null || quota == null || targetBytes == null) return _Block.none;
  if (targetBytes >= quota) return _Block.none;
  if (sub.pendingPlan != null) return _Block.pending;
  final int? used = sub.usedBytes;
  return (used != null && used > targetBytes) ? _Block.usage : _Block.none;
}

String _storageText(AppLocalizations l10n, int bytes) {
  final double gb = bytes / _bytesPerGb;
  return l10n.plansStorage(
    gb == gb.truncateToDouble() ? '${gb.toInt()}' : gb.toStringAsFixed(1),
  );
}

String _planName(BuildContext context, PlanEntity plan) {
  final bool ar = Localizations.localeOf(context).languageCode == 'ar';
  final String localized = ar ? plan.nameAr : plan.nameEn;
  return localized.trim().isNotEmpty ? localized : plan.name;
}

class PlansScreen extends ConsumerWidget {
  const PlansScreen({super.key, this.onSubscribe});

  /// Null = subscribe buttons are disabled (until FL-03 wires checkout).
  final void Function(PlanSelection selection)? onSubscribe;

  static const List<String> paidCodes = <String>[
    'pro',
    'max',
    'ultra',
    'infinity',
  ];

  static Key cardKey(String code) => Key('plans-card-$code');
  static Key subscribeKey(String code) => Key('plans-subscribe-$code');
  static Key blockedKey(String code) => Key('plans-blocked-$code');
  static const Key currentBadgeKey = Key('plans-current-badge');
  static const Key trialBannerKey = Key('plans-trial-banner');
  static const Key loadingKey = Key('plans-loading');
  static const Key gbFieldKey = Key('plans-gb-field');
  static const Key gbSliderKey = Key('plans-gb-slider');
  static const Key quotePriceKey = Key('plans-quote-price');
  static const Key quoteLoadingKey = Key('plans-quote-loading');
  static const Key quoteErrorKey = Key('plans-quote-error');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<List<PlanEntity>> plans = ref.watch(plansProvider);
    final SubscriptionStateEntity? sub =
        ref.watch(mySubscriptionProvider).value;

    return Scaffold(
      appBar: CavalloAppBar(title: Text(l10n.plansTitle)),
      body: Column(
        children: <Widget>[
          const StorageUsageWidget(),
          Expanded(
            child: switch (plans) {
              AsyncData(:final value) => _PlansList(
                plans: <PlanEntity>[
                  for (final PlanEntity p in value)
                    if (paidCodes.contains(p.code)) p,
                ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
                sub: sub,
                onSubscribe: onSubscribe,
              ),
              AsyncError(:final error) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        localizedApiError(l10n, error),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      AppButton(
                        label: l10n.commonRetry,
                        variant: AppButtonVariant.outlined,
                        onPressed: () => ref.invalidate(plansProvider),
                      ),
                    ],
                  ),
                ),
              ),
              _ => const Center(
                child: CircularProgressIndicator(key: loadingKey),
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _PlansList extends StatelessWidget {
  const _PlansList({
    required this.plans,
    required this.sub,
    required this.onSubscribe,
  });

  final List<PlanEntity> plans;
  final SubscriptionStateEntity? sub;
  final void Function(PlanSelection)? onSubscribe;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = context.appColors;
    final SubscriptionStateEntity? s = sub;
    if (plans.isEmpty) return Center(child: Text(l10n.plansEmpty));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        if (s != null && s.plan?.code == 'free' && s.daysLeft != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 12),
            child: Container(
              key: PlansScreen.trialBannerKey,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.brandSubtle,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.hourglass_bottom_outlined,
                    color: colors.brandText,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.plansTrialDaysLeft(
                        s.daysLeft! < 0 ? 0 : s.daysLeft!,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        for (final PlanEntity plan in plans)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 12),
            child:
                plan.code == 'infinity'
                    ? _InfinityCard(
                      plan: plan,
                      isCurrent: s?.plan?.code == plan.code,
                      sub: s,
                      onSubscribe: onSubscribe,
                    )
                    : _FixedCard(
                      plan: plan,
                      isCurrent: s?.plan?.code == plan.code,
                      sub: s,
                      onSubscribe: onSubscribe,
                    ),
          ),
        const LegalLinksFooter(),
      ],
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({
    required this.plan,
    required this.isCurrent,
    required this.children,
  });

  final PlanEntity plan;
  final bool isCurrent;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      key: PlansScreen.cardKey(plan.code),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCurrent ? colors.brand : colors.outline,
          width: isCurrent ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(_planName(context, plan), style: text.titleMedium),
              ),
              Wrap(
                spacing: 8,
                children: <Widget>[
                  if (plan.isFeatured) const FeaturedBadge(),
                  if (isCurrent)
                    Container(
                      key: PlansScreen.currentBadgeKey,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.brandSubtle,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        context.l10n.plansCurrentPlanBadge,
                        style: text.labelSmall?.copyWith(
                          color: colors.brandText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

Widget _blockedNote(BuildContext context, String code, _Block block) {
  if (block == _Block.none) return const SizedBox.shrink();
  final AppLocalizations l10n = context.l10n;
  return Padding(
    padding: const EdgeInsetsDirectional.only(top: 8),
    child: Text(
      block == _Block.usage
          ? l10n.errorDowngradeBlockedUsage
          : l10n.errorDowngradeAlreadyPending,
      key: PlansScreen.blockedKey(code),
      style: TextStyle(color: context.appColors.dangerText),
    ),
  );
}

Widget _subscribeButton(
  BuildContext context,
  PlanEntity plan,
  bool isCurrent,
  VoidCallback? onPressed,
) {
  return Padding(
    padding: const EdgeInsetsDirectional.only(top: 12),
    child: SizedBox(
      width: double.infinity,
      child: AppButton(
        key: PlansScreen.subscribeKey(plan.code),
        label:
            isCurrent ? context.l10n.plansRenew : context.l10n.plansSubscribe,
        onPressed: onPressed,
      ),
    ),
  );
}

class _FixedCard extends StatelessWidget {
  const _FixedCard({
    required this.plan,
    required this.isCurrent,
    required this.sub,
    required this.onSubscribe,
  });

  final PlanEntity plan;
  final bool isCurrent;
  final SubscriptionStateEntity? sub;
  final void Function(PlanSelection)? onSubscribe;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final int? bytes = plan.storageBytes;
    final String? price = plan.priceEgp;
    final _Block block = _blockFor(sub, bytes);
    final void Function(PlanSelection)? cb = onSubscribe;

    return _CardShell(
      plan: plan,
      isCurrent: isCurrent,
      children: <Widget>[
        if (price != null)
          Text(
            AppFormatters.of(context).price(price, 'egp'),
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        if (bytes != null) Text(_storageText(context.l10n, bytes)),
        _blockedNote(context, plan.code, block),
        _subscribeButton(
          context,
          plan,
          isCurrent,
          (block == _Block.none && cb != null)
              ? () => cb(PlanSelection(planCode: plan.code))
              : null,
        ),
      ],
    );
  }
}

class _InfinityCard extends ConsumerStatefulWidget {
  const _InfinityCard({
    required this.plan,
    required this.isCurrent,
    required this.sub,
    required this.onSubscribe,
  });

  final PlanEntity plan;
  final bool isCurrent;
  final SubscriptionStateEntity? sub;
  final void Function(PlanSelection)? onSubscribe;

  @override
  ConsumerState<_InfinityCard> createState() => _InfinityCardState();
}

class _InfinityCardState extends ConsumerState<_InfinityCard> {
  final TextEditingController _controller = TextEditingController(
    text: '$kInfinityMinGb',
  );
  Timer? _timer;
  int _gb = kInfinityMinGb;
  bool _valid = true;
  bool _loading = true;
  CustomQuote? _quote;
  Object? _error;

  /// Bumped on every change so a late response of an old GB is ignored.
  int _token = 0;

  @override
  void initState() {
    super.initState();
    _start(Duration.zero);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _start(Duration delay) {
    _timer?.cancel();
    final int token = ++_token;
    final int gb = _gb;
    _timer = Timer(delay, () => _fetch(gb, token));
  }

  Future<void> _fetch(int gb, int token) async {
    try {
      final CustomQuote quote = await ref
          .read(subscriptionRepositoryProvider)
          .getCustomQuote(gb);
      if (!mounted || token != _token) return;
      setState(() {
        _quote = quote;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || token != _token) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  void _select(int gb) {
    if (gb == _gb && _valid) return;
    _controller.text = '$gb';
    setState(() {
      _gb = gb;
      _valid = true;
      _quote = null;
      _error = null;
      _loading = true;
    });
    _start(kQuoteDebounce);
  }

  void _onFieldChanged(String value) {
    final int? gb = int.tryParse(value);
    if (gb == null || gb < kInfinityMinGb || gb > kInfinityMaxGb) {
      _timer?.cancel();
      _token++;
      setState(() {
        _valid = false;
        _quote = null;
        _error = null;
        _loading = false;
      });
      return;
    }
    if (gb == _gb && _valid) return;
    setState(() {
      _gb = gb;
      _valid = true;
      _quote = null;
      _error = null;
      _loading = true;
    });
    _start(kQuoteDebounce);
  }

  void _retry() {
    setState(() {
      _error = null;
      _loading = true;
    });
    _start(Duration.zero);
  }

  Widget _quoteView(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = context.appColors;
    final TextTheme text = Theme.of(context).textTheme;
    final Object? error = _error;
    final CustomQuote? quote = _quote;

    if (!_valid) return const SizedBox.shrink();
    if (_loading) {
      return Semantics(
        label: l10n.plansQuoteLoading,
        child: const SizedBox(
          key: PlansScreen.quoteLoadingKey,
          height: 24,
          width: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            localizedApiError(l10n, error),
            key: PlansScreen.quoteErrorKey,
            style: TextStyle(color: colors.dangerText),
          ),
          TextButton(onPressed: _retry, child: Text(l10n.commonRetry)),
        ],
      );
    }
    if (quote == null) return const SizedBox.shrink();
    return Text(
      AppFormatters.of(context).price(quote.priceEgp, 'egp'),
      key: PlansScreen.quotePriceKey,
      style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppColors colors = context.appColors;
    final CustomQuote? quote = _quote;
    final _Block block = _blockFor(widget.sub, quote?.quotaBytes);
    final void Function(PlanSelection)? cb = widget.onSubscribe;
    final bool canSubscribe =
        _valid && quote != null && block == _Block.none && cb != null;

    return _CardShell(
      plan: widget.plan,
      isCurrent: widget.isCurrent,
      children: <Widget>[
        Text(
          l10n.plansCustomStorageLabel,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
        ),
        Slider(
          key: PlansScreen.gbSliderKey,
          min: kInfinityMinGb.toDouble(),
          max: kInfinityMaxGb.toDouble(),
          divisions: kInfinityMaxGb - kInfinityMinGb,
          value: _gb.toDouble(),
          onChanged: (double v) => _select(v.round()),
        ),
        TextField(
          key: PlansScreen.gbFieldKey,
          controller: _controller,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          decoration: InputDecoration(
            labelText: l10n.plansGbFieldLabel,
            errorText:
                _valid
                    ? null
                    : l10n.plansGbRange(kInfinityMinGb, kInfinityMaxGb),
          ),
          onChanged: _onFieldChanged,
        ),
        const SizedBox(height: 12),
        _quoteView(context),
        _blockedNote(context, widget.plan.code, block),
        _subscribeButton(
          context,
          widget.plan,
          widget.isCurrent,
          canSubscribe
              ? () => cb(PlanSelection(planCode: widget.plan.code, gb: _gb))
              : null,
        ),
      ],
    );
  }
}
