import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

final RegExp _subKey = RegExp(
  r'^(plans|subLocked|subBanner|subPurge|subChoose|storageUsage|storageSize|storageQuota)',
);
final RegExp _placeholder = RegExp(r'\{([A-Za-z_]\w*)\s*[,}]');
// Lead bytes of UTF-8 Arabic read as Latin-1/cp1252 (Ø, Ù ...). × and ÷ excluded.
final RegExp _mojibake = RegExp(r'[\u00C0-\u00D6\u00D8-\u00F6\u00F8-\u00FF]');

Set<String> _placeholders(String message) =>
    _placeholder.allMatches(message).map((m) => m.group(1)!).toSet();

Map<String, dynamic> _load(String name) {
  final List<int> bytes = File('lib/l10n/$name').readAsBytesSync();
  expect(
    bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF,
    isFalse,
    reason: '$name has a UTF-8 BOM',
  );
  final String text = utf8.decode(bytes); // throws on malformed UTF-8
  expect(text.contains('\uFFFD'), isFalse, reason: '$name has U+FFFD');
  return jsonDecode(text) as Map<String, dynamic>;
}

void main() {
  late Map<String, dynamic> en;
  late Map<String, dynamic> ar;

  setUpAll(() {
    en = _load('app_en.arb');
    ar = _load('app_ar.arb');
  });

  test('Arabic messages are clean UTF-8 (no mojibake)', () {
    for (final String key in ar.keys.where((k) => !k.startsWith('@'))) {
      final Object? v = ar[key];
      if (v is! String) continue;
      expect(_mojibake.hasMatch(v), isFalse, reason: 'mojibake in ar "$key"');
    }
  });

  test('subscription keys: en placeholders are declared in metadata', () {
    for (final String key in en.keys.where(_subKey.hasMatch)) {
      if (key.startsWith('@')) continue;
      final Set<String> used = _placeholders(en[key] as String);
      if (used.isEmpty) continue;
      final Object? meta = en['@$key'];
      final Object? declared = meta is Map ? meta['placeholders'] : null;
      expect(declared, isA<Map>(), reason: '"$key" has no placeholders meta');
      expect(
        (declared as Map).keys.toSet().containsAll(used),
        isTrue,
        reason: '"$key" uses $used but declares ${declared.keys}',
      );
    }
  });

  test('subscription keys: ar placeholders are a subset of en', () {
    for (final String key in en.keys.where(_subKey.hasMatch)) {
      if (key.startsWith('@')) continue;
      expect(ar.containsKey(key), isTrue, reason: 'missing in ar: $key');
      final Set<String> extra = _placeholders(
        ar[key] as String,
      ).difference(_placeholders(en[key] as String));
      expect(extra, isEmpty, reason: 'ar "$key" uses unknown $extra');
    }
  });
}
