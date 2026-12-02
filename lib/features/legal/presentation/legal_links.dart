import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n_context.dart';
import '../../../l10n/app_localizations.dart';
import '../../../routing/route_names.dart';

/// The four policy pages as route names, in display order.
const List<String> kLegalRouteNames = <String>[
  RouteNames.legalPrivacy,
  RouteNames.legalTerms,
  RouteNames.legalRefund,
  RouteNames.legalContact,
];

String legalRouteTitle(AppLocalizations l10n, String routeName) =>
    switch (routeName) {
      RouteNames.legalPrivacy => l10n.legalPrivacyTitle,
      RouteNames.legalTerms => l10n.legalTermsTitle,
      RouteNames.legalRefund => l10n.legalRefundTitle,
      _ => l10n.legalContactTitle,
    };

/// A wrapped row of text buttons to the policy pages. Used under the plans.
class LegalLinksFooter extends StatelessWidget {
  const LegalLinksFooter({super.key});

  static Key linkKey(String routeName) => Key('legal-link-$routeName');

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 4,
      children: <Widget>[
        for (final String name in kLegalRouteNames)
          TextButton(
            key: linkKey(name),
            onPressed: () => context.pushNamed(name),
            child: Text(legalRouteTitle(l10n, name)),
          ),
      ],
    );
  }
}
