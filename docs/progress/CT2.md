## CT2 - Country picker widget + business onboarding/edit - STATUS: APPLIED (2026-12-04)
SUMMARY: Added CountryPickerField (offline, 22 Arab countries, search, flag, ar/en names, returns ISO2). Replaced the free-text country field in onboarding and edit. The public profile now shows the country name via countryDisplayName. Updated the two onboarding tests for the new field and index shift. Added a widget test file.
FILES: NEW lib/core/widgets/country_picker_field.dart, NEW test/core/widgets/country_picker_field_test.dart; EDIT business_onboarding_screen.dart, business_profile_edit_screen.dart, business_profile_public_screen.dart, business_onboarding_screen_test.dart, business_onboarding_category_test.dart.
INTERFACES:
- `class CountryOption { const CountryOption(String iso2, String nameEn, String nameAr); final String iso2, nameEn, nameAr; String get flag; String nameFor(String languageCode); }`
- `const List<CountryOption> kCountries` (22 entries, CT1 order)
- `String countryDisplayName(String? iso2, Locale locale)`
- `class CountryPickerField extends StatelessWidget { const CountryPickerField({super.key, required String? value, required ValueChanged<String> onChanged, String? errorText, bool enabled = true}); }`
- Keys: countryPicker_field, countryPicker_value, countryPicker_sheet, countryPicker_search, countryPicker_item_<ISO2>, countryPicker_empty.
DECISIONS:
- Sheet strings (search hint, empty text) live in a private const map inside country_picker_field.dart, chosen by locale. The ARB files are untouched because generated l10n is committed and gen-l10n cannot run in the applier. The label uses the existing searchFilterCountry key.
- The class is named CountryOption, not Country, to avoid a clash with intl_phone_field's Country class.
- `flag` is a getter built from the ISO2 letters, so no emoji literals are typed.
- Search folds case and Arabic short-vowel marks, and matches the Arabic name, the English name or the ISO2.
- The required-country check is in _submit of both screens. It runs after Form.validate() and shows both errors at once. The repo is not called when the country is missing.
DEVIATIONS:
1. The brief says to follow how the category (_categoryId/_categoryError) is validated in _submit. The context file shows no such validation: the category is optional and _categoryError is set only from backend errors. The context file wins, so I wrote an explicit country check instead (see DECISIONS).
2. The class docstring line saying country is free text is NOT edited. That part of the file (lines 20-120) is not in the context file, so I could not copy ANCHOR/BEFORE byte for byte. Carried over.
3. Several edits have a blank line directly under the ANCHOR in the real file. I picked anchors and BEFORE blocks so that no blank line sits between ANCHOR and BEFORE. Where a blank line occurs inside BEFORE (the _submit edits), it is copied as is.
4. _fillRequiredFields keeps its `country = 'Egypt'` default and maps it to 'EG'. Unseen callers (lines 146-230, 260+ of that test file) that still pass 'Egypt' keep working.
5. 7 files changed, not 9 (the brief counted 2 new + 5 edits + possible extras).
6. In the edit screen, `changedCountry` is unchanged (`country == original.country ? null : country`), because `country` is now the nullable `_country`.
TESTS: NOT RUN (flutter analyze, flutter test, all widget tests). The QUICK python check of kCountries against handoff/CT1_countries.py is the only check available to the applier. Run the FULL commands on Windows.
CARRY-OVER:
- Class docstring line in business_onboarding_screen.dart that still says country is free text (one short edit once those lines are in the context).
- No edit-screen test for the picker exists.
RISKS:
- Widget tests were not run by Claude.
- Legacy non-ISO2 country values on old profiles show unchanged. The user must pick a real country to change them. The edit-screen change detection sends nothing until they do.
- Unseen tests in business_onboarding_screen_test.dart (lines 146-230, 260+) or public-screen tests may use TextFormField indices or country text that I could not check. The "Country is required." test should pass because no country is picked, but this is unverified.
- business_profile_public_screen.dart line ~340 uses `Localizations.localeOf(context)`. That scope is not fully visible, so `context` is assumed to be in scope. If it is not, flutter analyze will flag it.
- The ANCHOR/BEFORE edits depend on apply_edits.py handling CRLF files given the LF-normalised context.APPLIER NOTES (Instinct): Context file was built by Instinct with collect.py (ranges), not by the GPT script, because GPT's script was generic (symbols dropped from the index). GPT recommended splitting CT2 into CT2A/CT2B; Ahmed's rule is one Claude message per part, so the brief fixed the scope to 7 files and Claude delivered all of it in one answer. Waiver recorded: CT2 branch was cut from part/CV00M; CT1 (backend) is APPLIED, not VERIFIED, in docs/progress. Applied 23 edits with apply_edits.py, no hand edits to code. Quick check run here: kCountries equals ARAB_COUNTRIES (22, same order), no _countryController left. flutter analyze and flutter test: NOT RUN (no Flutter here).
