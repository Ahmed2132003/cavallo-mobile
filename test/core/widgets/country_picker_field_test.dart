import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/core/widgets/country_picker_field.dart';
import 'package:social_commerce_app/l10n/app_localizations.dart';

Widget _harness({
  String? value,
  ValueChanged<String>? onChanged,
  String? errorText,
  Locale locale = const Locale('en'),
}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: CountryPickerField(
          value: value,
          onChanged: onChanged ?? (_) {},
          errorText: errorText,
        ),
      ),
    ),
  );
}

/// Tall surface so every list row is visible without scrolling.
void _useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Finder _items() => find.byWidgetPredicate((widget) {
  final key = widget.key;
  return widget is ListTile &&
      key is ValueKey<String> &&
      key.value.startsWith('countryPicker_item_');
});

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('countryPicker_field')));
  await tester.pumpAndSettle();
}

void main() {
  test('kCountries has the 22 CT1 ISO2 codes', () {
    final codes = kCountries.map((c) => c.iso2).toList();
    expect(codes.length, 22);
    expect(codes.toSet().length, 22);
    expect(codes, containsAll(<String>['EG', 'SA', 'AE', 'YE', 'DZ']));
  });

  test('countryDisplayName handles ar, en, null and unknown', () {
    expect(countryDisplayName('EG', const Locale('ar')), 'مصر');
    expect(countryDisplayName('EG', const Locale('en')), 'Egypt');
    expect(countryDisplayName(' eg ', const Locale('en')), 'Egypt');
    expect(countryDisplayName(null, const Locale('en')), '');
    expect(countryDisplayName('Egypt', const Locale('en')), 'Egypt');
  });

  testWidgets('shows empty value when nothing selected', (tester) async {
    await tester.pumpWidget(_harness());
    await tester.pumpAndSettle();
    final text = tester.widget<Text>(
      find.byKey(const Key('countryPicker_value')),
    );
    expect(text.data, '');
  });

  testWidgets('tap opens sheet and selecting Egypt calls onChanged with EG', (
    tester,
  ) async {
    _useTallSurface(tester);
    final picked = <String>[];
    await tester.pumpWidget(_harness(onChanged: picked.add));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('countryPicker_sheet')), findsNothing);
    await _openSheet(tester);
    expect(find.byKey(const Key('countryPicker_sheet')), findsOneWidget);

    await tester.tap(find.byKey(const Key('countryPicker_item_EG')));
    await tester.pumpAndSettle();

    expect(picked, <String>['EG']);
    expect(find.byKey(const Key('countryPicker_sheet')), findsNothing);
  });

  testWidgets('search filters and empty state shows', (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_harness());
    await tester.pumpAndSettle();
    await _openSheet(tester);
    expect(_items(), findsNWidgets(22));

    final search = find.byKey(const Key('countryPicker_search'));
    await tester.enterText(search, 'sau');
    await tester.pumpAndSettle();
    expect(_items(), findsOneWidget);
    expect(find.byKey(const Key('countryPicker_item_SA')), findsOneWidget);

    await tester.enterText(search, 'zzz');
    await tester.pumpAndSettle();
    expect(_items(), findsNothing);
    expect(find.byKey(const Key('countryPicker_empty')), findsOneWidget);

    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    expect(_items(), findsNWidgets(22));
    expect(find.byKey(const Key('countryPicker_empty')), findsNothing);
  });

  testWidgets('Arabic locale shows Arabic names and RTL', (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_harness(locale: const Locale('ar')));
    await tester.pumpAndSettle();
    await _openSheet(tester);

    expect(find.text('مصر'), findsOneWidget);
    expect(find.text('Egypt'), findsNothing);
    final sheetContext = tester.element(
      find.byKey(const Key('countryPicker_sheet')),
    );
    expect(Directionality.of(sheetContext), TextDirection.rtl);

    // The other-language name still matches in search.
    await tester.enterText(
      find.byKey(const Key('countryPicker_search')),
      'egypt',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('countryPicker_item_EG')), findsOneWidget);
  });

  testWidgets('preselected value shows flag and name', (tester) async {
    await tester.pumpWidget(_harness(value: 'EG'));
    await tester.pumpAndSettle();
    final text = tester.widget<Text>(
      find.byKey(const Key('countryPicker_value')),
    );
    // Regional indicators E (U+1F1EA) and G (U+1F1EC).
    expect(text.data, '\u{1F1EA}\u{1F1EC} Egypt');
  });

  testWidgets('errorText is rendered', (tester) async {
    await tester.pumpWidget(_harness(errorText: 'Country is required.'));
    await tester.pumpAndSettle();
    expect(find.text('Country is required.'), findsOneWidget);
  });
}
