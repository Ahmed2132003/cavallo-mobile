import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_context.dart';
import '../../../core/widgets/cavallo_app_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../legal_content.dart';

/// Shows one policy page (privacy, terms, refund and cancellation, contact).
///
/// Public: reachable signed in or signed out (Paymob reviews these pages).
/// The text follows the app language; the button in the app bar switches the
/// document language without changing the app language.
class LegalDocumentScreen extends StatefulWidget {
  const LegalDocumentScreen({required this.doc, super.key});

  final LegalDoc doc;

  static const Key languageToggleKey = Key('legal-language-toggle');
  static const Key bodyKey = Key('legal-body');

  /// Page title for [doc] in the current app language.
  static String titleOf(AppLocalizations l10n, LegalDoc doc) => switch (doc) {
    LegalDoc.privacy => l10n.legalPrivacyTitle,
    LegalDoc.terms => l10n.legalTermsTitle,
    LegalDoc.refund => l10n.legalRefundTitle,
    LegalDoc.contact => l10n.legalContactTitle,
  };

  @override
  State<LegalDocumentScreen> createState() => _LegalDocumentScreenState();
}

// Language names are written in their own language on purpose.
const String _kArabicName = 'العربية';
const String _kEnglishName = 'English';

class _LegalDocumentScreenState extends State<LegalDocumentScreen> {
  String? _override;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String appLang = Localizations.localeOf(context).languageCode;
    final String lang = _override ?? appLang;
    final bool ar = lang == 'ar';
    final TextTheme text = Theme.of(context).textTheme;
    final List<LegalBlock> blocks = legalBlocks(widget.doc, lang);

    return Scaffold(
      appBar: CavalloAppBar(
        title: Text(LegalDocumentScreen.titleOf(l10n, widget.doc)),
        actions: <Widget>[
          TextButton(
            key: LegalDocumentScreen.languageToggleKey,
            onPressed: () => setState(() => _override = ar ? 'en' : 'ar'),
            child: Text(ar ? _kEnglishName : _kArabicName),
          ),
        ],
      ),
      body: Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: SelectionArea(
          child: ListView(
            key: LegalDocumentScreen.bodyKey,
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              Text(
                '${l10n.legalLastUpdated}: '
                '${ar ? kLegalLastUpdatedAr : kLegalLastUpdatedEn}',
                style: text.bodySmall,
              ),
              for (final LegalBlock block in blocks)
                switch (block.kind) {
                  LegalBlockKind.heading => Padding(
                    padding: const EdgeInsets.only(top: 20, bottom: 6),
                    child: Text(block.text, style: text.titleMedium),
                  ),
                  LegalBlockKind.paragraph => Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(block.text, style: text.bodyMedium),
                  ),
                  LegalBlockKind.bullet => Padding(
                    padding: const EdgeInsetsDirectional.only(
                      top: 4,
                      start: 12,
                    ),
                    child: Text(
                      '\u2022 ${block.text}',
                      style: text.bodyMedium,
                    ),
                  ),
                },
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
