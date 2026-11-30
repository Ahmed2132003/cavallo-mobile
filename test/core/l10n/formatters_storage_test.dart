import 'package:flutter_test/flutter_test.dart';
import 'package:social_commerce_app/core/l10n/formatters.dart';
import 'package:social_commerce_app/l10n/app_localizations_en.dart';

void main() {
  final AppFormatters f = AppFormatters(AppLocalizationsEn());
  const int mb = 1024 * 1024;
  const int gb = 1024 * mb;

  test('bytes and negatives', () {
    expect(f.storageSize(0), '0 B');
    expect(f.storageSize(-5), '0 B');
    expect(f.storageSize(1023), '1023 B');
  });
  test('kilobytes with one decimal', () {
    expect(f.storageSize(1536), '1.5 KB');
  });
  test('megabytes', () {
    expect(f.storageSize(512 * mb), '512 MB');
  });
  test('gigabytes (floor to one decimal)', () {
    expect(f.storageSize(5 * gb), '5 GB');
    expect(f.storageSize(gb + gb ~/ 4), '1.2 GB');
  });
}
