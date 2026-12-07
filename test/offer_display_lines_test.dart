import 'package:flutter_test/flutter_test.dart';
import 'package:hala_talab_partners/utils/offer_display_lines.dart';

void main() {
  test('rounding split shows exact line amounts and exact group total', () {
    expect(formatOfferAmount(1285.71 * 4), '5142.84');
    expect(formatOfferAmount(1285.72 * 3), '3857.16');
    expect(formatOfferAmount(1285.71 * 4 + 1285.72 * 3), '9000');
  });
  test('whole dinars remain easy to read', () {
    expect(formatOfferAmount(1500), '1500');
    expect(formatOfferAmount(0), '0');
    expect(formatOfferAmount(1500.5), '1500.50');
  });
}
