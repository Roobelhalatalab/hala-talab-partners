import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';

class ReportsSnapshot {
  const ReportsSnapshot({
    required this.orders,
    required this.reviews,
    required this.loadedAt,
  });

  final List<Map<String, dynamic>> orders;
  final List<Map<String, dynamic>> reviews;
  final DateTime loadedAt;
}

/// Read-only Supabase boundary for merchant reports and analytics.
///
/// Stage 66 deliberately filters the order window at the database level instead
/// of downloading the store's full order history on every refresh.
class ReportsRepository {
  ReportsRepository._();

  static final ReportsRepository instance = ReportsRepository._();

  SupabaseClient get _client => Supabase.instance.client;

  Future<ReportsSnapshot> loadSnapshot({required int days}) async {
    final store = await AuthService.instance.getCurrentStore();
    final storeId = store?['id']?.toString();
    if (storeId == null || storeId.isEmpty) {
      return ReportsSnapshot(
        orders: const [],
        reviews: const [],
        loadedAt: DateTime.now(),
      );
    }

    final safeDays = days.clamp(1, 365);
    final now = DateTime.now();
    final iraqNow = now.toUtc().add(const Duration(hours: 3));
    final start = DateTime.utc(iraqNow.year, iraqNow.month, iraqNow.day)
        .subtract(Duration(days: safeDays - 1));
    final from = start.toIso8601String().substring(0, 10);
    final until = DateTime.utc(iraqNow.year, iraqNow.month, iraqNow.day + 1)
        .toIso8601String().substring(0, 10);
    final ordersFuture = _loadReportRows(storeId, from, until);
    // Product detail stays live-only; archived rows have totals, not item details.
    final liveItemsFuture = _loadLiveItems(storeId, start.subtract(const Duration(hours: 3)).toIso8601String());

    Future<List<Map<String, dynamic>>> reviewsFuture() async {
      try {
        final rows = await _client
            .from('store_reviews')
            .select('rating, created_at')
            .eq('store_id', storeId)
            .order('created_at', ascending: false);
        return List<Map<String, dynamic>>.from(rows);
      } on PostgrestException {
        return const [];
      }
    }

    final results = await Future.wait([ordersFuture, liveItemsFuture, reviewsFuture()]);
    final orders = results[0];
    final itemsById = {for (final row in results[1]) row['id'].toString(): row['order_items']};
    for (final row in orders) {
      if (row['archived'] != true) row['order_items'] = itemsById[row['id'].toString()] ?? const [];
    }
    final reviews = results[2];
    return ReportsSnapshot(orders: orders, reviews: reviews, loadedAt: now);
  }

  /// Counts each order once in the merchant's selected calendar year.
  /// The half-open local-month range is converted to UTC for created_at queries.
  /// Pages avoid silently truncating stores with more than 1000 orders.
  Future<List<Map<String, dynamic>>> loadMonthlyOrderCounts({required int year}) async {
    final store = await AuthService.instance.getCurrentStore();
    final storeId = store?['id']?.toString();
    if (storeId == null || storeId.isEmpty) {
      throw StateError('STORE_NOT_FOUND');
    }
    final rows = await _loadReportRows(storeId, '$year-01-01', '${year + 1}-01-01');
    final months = List.generate(12, (index) => <String, dynamic>{
      'month': index + 1, 'total': 0, 'completed': 0, 'cancelled': 0, 'incomplete': 0,
    });
    for (final order in rows) {
      final created = DateTime.tryParse(order['report_day']?.toString() ?? '');
      if (created == null || created.year != year) continue;
      final month = months[created.month - 1];
      final count = int.parse(order['order_count'].toString());
      month['total'] = (month['total'] as int) + count;
      final status = order['status']?.toString().trim().toLowerCase() ?? '';
      final group = status == 'delivered' || status == 'completed'
          ? 'completed'
          : const {'cancelled', 'canceled', 'rejected'}.contains(status)
              ? 'cancelled' : 'incomplete';
      month[group] = (month[group] as int) + count;
    }
    return months;
  }

  /// Loads only the selected store orders that were created inside one
  /// calendar month.  The month boundaries are built in local time and
  /// converted to UTC before querying `created_at`, matching the monthly
  /// counters above.  Pagination prevents Supabase row limits from hiding
  /// orders in a busy month.
  Future<List<Map<String, dynamic>>> loadMonthlyOrders({
    required int year,
    required int month,
  }) async {
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'Month must be between 1 and 12');
    }
    final store = await AuthService.instance.getCurrentStore();
    final storeId = store?['id']?.toString();
    if (storeId == null || storeId.isEmpty) {
      throw StateError('STORE_NOT_FOUND');
    }

    final startLocal = DateTime.utc(year, month, 1).subtract(const Duration(hours: 3));
    final endLocal = month == 12
        ? DateTime.utc(year + 1, 1, 1).subtract(const Duration(hours: 3))
        : DateTime.utc(year, month + 1, 1).subtract(const Duration(hours: 3));
    final from = startLocal.toUtc().toIso8601String();
    final until = endLocal.toUtc().toIso8601String();

    const pageSize = 500;
    final result = <Map<String, dynamic>>[];
    for (var offset = 0; ; offset += pageSize) {
      final page = List<Map<String, dynamic>>.from(await _client
          .from('orders')
          .select('*, order_items(*)')
          .eq('store_id', storeId)
          .gte('created_at', from)
          .lt('created_at', until)
          .order('created_at', ascending: false)
          .order('id', ascending: false)
          .range(offset, offset + pageSize - 1));
      result.addAll(page);
      if (page.length < pageSize) break;
    }
    return result;
  }

  Future<List<Map<String, dynamic>>> _loadReportRows(String storeId, String from, String until) async {
    const pageSize = 500;
    final result = <Map<String, dynamic>>[];
    for (var offset = 0; ; offset += pageSize) {
      final page = List<Map<String, dynamic>>.from(await _client
          .from('ht_order_report_rows_v1').select().eq('store_id', storeId)
          .gte('report_day', from).lt('report_day', until)
          .order('report_day').order('id').range(offset, offset + pageSize - 1));
      result.addAll(page);
      if (page.length < pageSize) return result;
    }
  }

  Future<List<Map<String, dynamic>>> _loadLiveItems(String storeId, String from) async {
    const pageSize = 500;
    final result = <Map<String, dynamic>>[];
    for (var offset = 0; ; offset += pageSize) {
      final page = List<Map<String, dynamic>>.from(await _client.from('orders')
          .select('id,order_items(product_id,product_name,quantity,unit_price,total_price)')
          .eq('store_id', storeId).gte('created_at', from)
          .order('created_at').order('id').range(offset, offset + pageSize - 1));
      result.addAll(page);
      if (page.length < pageSize) return result;
    }
  }

  Future<Map<String, dynamic>> loadSalesOverview() async {
    final result = await _client.rpc('ht_store_sales_overview_v1');
    if (result is Map<String, dynamic>) return result;
    if (result is Map) return Map<String, dynamic>.from(result);
    return const <String, dynamic>{};
  }

}
