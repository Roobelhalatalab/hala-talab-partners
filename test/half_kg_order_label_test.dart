import 'package:flutter_test/flutter_test.dart';
import 'package:hala_talab_partners/utils/order_item_variant.dart';
void main() {
  test('historic snapshot displays weight without changing billing count', () {
    final item = {'product_name': 'لحم [0.5 كغم]'};
    expect(orderItemQuantityLabel(item, 1), '0.5 كغم');
    expect(orderItemQuantityLabel(item, 2), '1 كغم');
    expect(orderItemQuantityLabel(item, 3), '1.5 كغم');
    expect(orderItemQuantityLabel({'product_name': 'لحم'}, 3), '3');
  });
}
