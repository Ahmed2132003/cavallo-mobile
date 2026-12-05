import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/core/widgets/arab_phone_countries.dart';
import 'package:social_commerce_app/core/widgets/country_picker_field.dart';

void main() {
  group('kArabPhoneCountries', () {
    test('has 22 entries matching kCountries', () {
      expect(kArabPhoneCountries.length, 22);
      expect(
        kArabPhoneCountries.map((c) => c.code).toSet(),
        kCountries.map((c) => c.iso2).toSet(),
      );
    });
  });

  group('phoneInitialCountryCode', () {
    test('accepts supported codes, trims and upper-cases', () {
      expect(phoneInitialCountryCode('sa'), 'SA');
      expect(phoneInitialCountryCode(' ae '), 'AE');
    });

    test('falls back to EG', () {
      expect(phoneInitialCountryCode(null), 'EG');
      expect(phoneInitialCountryCode(''), 'EG');
      expect(phoneInitialCountryCode('US'), 'EG');
    });
  });

  group('isArabPhoneNumber', () {
    test('true for an Egyptian E.164 number', () {
      expect(isArabPhoneNumber('+201001234567'), isTrue);
    });

    test('false for other dial codes, null and empty', () {
      expect(isArabPhoneNumber('+14155550100'), isFalse);
      expect(isArabPhoneNumber(null), isFalse);
      expect(isArabPhoneNumber(''), isFalse);
    });
  });
}
