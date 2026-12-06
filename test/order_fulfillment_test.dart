import 'package:flutter_test/flutter_test.dart';
import 'package:hala_talab_partners/utils/order_fulfillment.dart';

void main() {
  test('legacy order defaults to delivery', () {
    expect(isPickupOrder({}), isFalse);
    expect(isPickupOrder({'fulfillment_type': 'delivery'}), isFalse);
  });
  test('pickup and legacy pickup types', () {
    expect(isPickupOrder({'fulfillment_type': 'pickup'}), isTrue);
    expect(isPickupOrder({'order_type': 'collection'}), isTrue);
  });
  test('pickup time in Iraq, including date change', () {
    expect(pickupOrderTime({'scheduled_pickup_at': '2026-12-06T22:30:00Z'}),
        '07/12 • 1:30 صباحاً');
    expect(pickupOrderTime({'scheduled_pickup_at': '2026-12-06T18:45:00Z'}), '06/12 • 9:45 مساءً');
    expect(pickupOrderTime({'scheduled_pickup_at': '2026-12-06T21:00:00Z'}), '07/12 • 12:00 صباحاً');
    expect(pickupOrderTime({'scheduled_pickup_at': '2026-12-06T09:00:00Z'}), '06/12 • 12:00 مساءً');
    expect(pickupOrderTime({'scheduled_pickup_at': '2026-12-06T06:05:00Z'}, language: 'en'), '06/12 • 9:05 AM');
    expect(pickupOrderTime({'scheduled_pickup_at': '2026-12-06T18:45:00Z'}, language: 'ku'), '06/12 • 9:45 ئێوارە');
    expect(pickupOrderTime({}), isNull);
    expect(pickupOrderTime({'scheduled_pickup_at': 'invalid'}), isNull);
  });
}
