import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:social_commerce_app/features/legal/legal_content.dart';
import 'package:social_commerce_app/features/legal/presentation/legal_document_screen.dart';
import 'package:social_commerce_app/l10n/app_localizations.dart';

Widget _app(LegalDoc doc, Locale locale) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: LegalDocumentScreen(doc: doc),
);

void main() {
  test('every document has blocks in both languages', () {
    for (final LegalDoc doc in LegalDoc.values) {
      expect(legalBlocks(doc, 'ar'), isNotEmpty, reason: '$doc ar');
      expect(legalBlocks(doc, 'en'), isNotEmpty, reason: '$doc en');
    }
  });

  test('no draft placeholders are left in the texts', () {
    for (final LegalDoc doc in LegalDoc.values) {
      for (final String lang in <String>['ar', 'en']) {
        for (final LegalBlock b in legalBlocks(doc, lang)) {
          expect(b.text.contains('[['), isFalse, reason: '$doc $lang');
        }
      }
    }
  });

  test('terms list the real prices', () {
    final String en = legalBlocks(
      LegalDoc.terms,
      'en',
    ).map((LegalBlock b) => b.text).join('\n');
    for (final String price in <String>['99', '199', '449', '500']) {
      expect(en.contains(price), isTrue, reason: price);
    }
  });

  testWidgets('English page shows the title and the toggle switches to Arabic', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(LegalDoc.refund, const Locale('en')));
    await tester.pumpAndSettle();
    expect(find.text('Refund and cancellation'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);

    await tester.tap(find.byKey(LegalDocumentScreen.languageToggleKey));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
  });

  testWidgets('Arabic app language shows the Arabic document', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(LegalDoc.contact, const Locale('ar')));
    await tester.pumpAndSettle();
    expect(find.text('تواصل معنا'), findsWidgets);
    expect(find.byKey(LegalDocumentScreen.bodyKey), findsOneWidget);
  });
}
