/// Read only saved order fields. Missing type means legacy delivery.
bool isPickupOrder(Map<String, dynamic> order) {
  final type = (order['fulfillment_type'] ?? order['order_type'] ??
          order['delivery_type'] ?? '')
      .toString().trim().toLowerCase();
  return type.contains('pickup') || type.contains('collection') ||
      type.contains('استلام');
}

/// Pickup timestamps are displayed in Iraq time (UTC+03:00).
String? pickupOrderTime(Map<String, dynamic> order, {String language = 'ar'}) {
  final raw = order['scheduled_pickup_at']?.toString();
  if (raw == null || raw.isEmpty) return null;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return null;
  final date = parsed.toUtc().add(const Duration(hours: 3));
  String two(int n) => n.toString().padLeft(2, '0');
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final isMorning = date.hour < 12;
  final period = switch (language) {
    'en' => isMorning ? 'AM' : 'PM',
    'ku' => isMorning ? 'بەیانی' : 'ئێوارە',
    _ => isMorning ? 'صباحاً' : 'مساءً',
  };
  return '${two(date.day)}/${two(date.month)} • $hour:${two(date.minute)} $period';
}
