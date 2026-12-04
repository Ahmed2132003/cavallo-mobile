## CT3 - Customer profile country picker + phone country codes everywhere - STATUS: APPLIED (2026-12-04)
SUMMARY: CT3 - Arab phone country codes follow the picked country (phone-only). New kArabPhoneCountries (22 Arab countries from the intl_phone_field list, filtered by kCountries), phoneInitialCountryCode(iso2) and isArabPhoneNumber(e164). Onboarding and edit screens now start the phone field on the picked country and restrict it to Arab codes. Tests added for the helpers and for the phone-follows-country behaviour.
FILES: NEW lib/core/widgets/arab_phone_countries.dart, NEW test/core/widgets/arab_phone_countries_test.dart; EDIT business_onboarding_screen.dart, business_profile_edit_screen.dart, business_onboarding_screen_test.dart.
DECISIONS:
- The customer-country picker is NOT in CT3. It is a separate later part, CT3B (customer profile data layer, screen and picker). The backend /api/v1/customers/me/ already has display_name, country, city.
- The CT1 waiver applies: CT1 was APPLIED, not VERIFIED.
- The GPT brief was reviewed and replaced by my own brief.
- No hand edits. The screen files are CRLF on disk and the applier kept CRLF.
INTERFACES:
- `final List<phone.Country> kArabPhoneCountries`
- `String phoneInitialCountryCode(String? iso2)`
- `bool isArabPhoneNumber(String? e164)`
DEVIATIONS: None. No hand edits.
CARRY-OVER: CT3B (customer profile data layer, screen and country picker).
RISKS: Widget tests and the lazy sheet list were not run. The two screen files are CRLF on disk.
TESTS: NOT RUN (flutter analyze, flutter test). Widget tests and the lazy sheet list were not run by Claude.
