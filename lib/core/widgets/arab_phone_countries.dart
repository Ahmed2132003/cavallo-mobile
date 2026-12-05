import 'package:intl_phone_field/countries.dart' as phone show Country, countries;

import 'country_picker_field.dart';

/// Part CT3: the `intl_phone_field` country list restricted to the same 22
/// Arab countries as [kCountries], in the package's own order. Pass it to
/// `IntlPhoneField.countries`. The prefix keeps the package's `Country`
/// away from this app's [CountryOption].
final List<phone.Country> kArabPhoneCountries =
    List<phone.Country>.unmodifiable(
  phone.countries.where(
    (country) => kCountries.any((option) => option.iso2 == country.code),
  ),
);

/// ISO2 to use as `IntlPhoneField.initialCountryCode`: [iso2] trimmed and
/// upper-cased when it is one of the 22 countries, otherwise `'EG'`.
String phoneInitialCountryCode(String? iso2) {
  final code = iso2?.trim().toUpperCase();
  if (code == null || code.isEmpty) return 'EG';
  for (final option in kCountries) {
    if (option.iso2 == code) return code;
  }
  return 'EG';
}

/// `true` when [e164] starts with `+` and its digits start with the dial
/// code of one of the 22 countries. `null`, empty and other codes give
/// `false`. Used to avoid handing an unsupported `initialValue` to the field.
bool isArabPhoneNumber(String? e164) {
  final value = e164?.trim();
  if (value == null || !value.startsWith('+')) return false;
  final digits = value.substring(1).replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return false;
  return kArabPhoneCountries.any(
    (country) =>
        country.dialCode.isNotEmpty && digits.startsWith(country.dialCode),
  );
}
