import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';

/// Additive prize management API. Existing orders, offers, and printing remain untouched.
/// Requires prize SQL to be installed before invoking these methods.
class PrizeManagementRepository {
  PrizeManagementRepository._();
  static final instance = PrizeManagementRepository._();
  SupabaseClient get _db => Supabase.instance.client;

  Future<String> _storeId() async {
    final id = (await AuthService.instance.getCurrentStore())?['id']?.toString();
    if (id == null || id.isEmpty) throw StateError('STORE_NOT_CONFIGURED');
    return id;
  }

  /// Read-only merchant-authorized metadata. Null means no prize or RPC unavailable.
  /// Never changes the existing order loading, printing, or status workflow.
  Future<Map<String, dynamic>?> orderPrizeMetadata(String orderId) async {
    if (orderId.isEmpty) return null;
    try {
      final result = await _db.rpc('ht_prize_order_metadata',
          params: {'p_order_id': orderId});
      if (result is Map) {
        final value = Map<String, dynamic>.from(result);
        if (value['has_prize'] != true) return null;
        // Resolve display names separately; never affect order processing.
        final rawItems = value['free_items'];
        if (rawItems is List) {
          final items = rawItems.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          final productIds = items.map((e) => e['product_id']?.toString()).whereType<String>().where((e) => e.isNotEmpty).toSet().toList();
          final variantIds = items.map((e) => e['variant_id']?.toString()).whereType<String>().where((e) => e.isNotEmpty).toSet().toList();
          final productNames = <String, String>{};
          final variantNames = <String, String>{};
          try {
            if (productIds.isNotEmpty) {
              final rows = await _db.from('products').select('id,name').inFilter('id', productIds);
              for (final row in rows) {
                final id = row['id']?.toString();
                final name = row['name']?.toString();
                if (id != null && name != null && name.isNotEmpty) productNames[id] = name;
              }
            }
          } catch (_) { /* Show a neutral fallback when names cannot be read. */ }
          try {
            if (variantIds.isNotEmpty) {
              final rows = await _db.from('product_variants').select('id,name').inFilter('id', variantIds);
              for (final row in rows) {
                final id = row['id']?.toString();
                final name = row['name']?.toString();
                if (id != null && name != null && name.isNotEmpty) variantNames[id] = name;
              }
            }
          } catch (_) { /* Variants may use a different display column. */ }
          for (final item in items) {
            item['product_display_name'] = productNames[item['product_id']?.toString()] ?? 'منتج مجاني';
            final variantId = item['variant_id']?.toString();
            item['variant_display_name'] = variantId == null ? null : (variantNames[variantId] ?? 'حجم محدد');
          }
          value['free_items'] = items;
        }
        return value;
      }
    } catch (_) {
      // Prize SQL may not yet be installed. Ordinary orders remain unaffected.
    }
    return null;
  }

  /// Server-authorized, read-only aggregate report. No direct access to other stores.
  Future<List<Map<String, dynamic>>> contestReport() async {
    final result = await _db.rpc('ht_prize_merchant_report',
        params: {'p_store_id': await _storeId()});
    if (result is! List) throw StateError('INVALID_PRIZE_REPORT_RESPONSE');
    return result.whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<List<Map<String, dynamic>>> listContests() async {
    final storeId = await _storeId();
    final data = await _db.from('ht_prize_contests')
        .select('id,store_id,title,description,status,starts_at,ends_at,image_url,image_path')
        .eq('store_id', storeId).order('starts_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  String contestImageUrl(Map<String, dynamic> contest) {
    final path = contest['image_path']?.toString() ?? '';
    if (path.isNotEmpty) {
      return _db.storage.from('product-images').getPublicUrl(path);
    }
    return contest['image_url']?.toString() ?? '';
  }

  Future<List<Map<String, dynamic>>> listCodes(String contestId, String groupId,
      {String search = '', int offset = 0, String filter = 'all'}) async {
    final result = await _db.rpc('ht_prize_manage_list_codes_v2', params: {
      'p_filter': filter,
      'p_contest_id': contestId, 'p_group_id': groupId,
      'p_search': search, 'p_limit': 50, 'p_offset': offset,
    });
    return List<Map<String, dynamic>>.from(result as List);
  }

  Future<String> createContest({required String title, required String description,
    required DateTime startsAt, required DateTime endsAt,
    bool showWhenExhausted = true, String? imagePath}) async {
    if (title.trim().isEmpty || !endsAt.isAfter(startsAt)) {
      throw ArgumentError('Invalid contest title or dates');
    }
    final id = await _db.rpc('ht_prize_create_contest_with_image', params: {
      'p_store_id': await _storeId(), 'p_title': title.trim(),
      'p_description': description.trim(),
      'p_starts_at': startsAt.toUtc().toIso8601String(),
      'p_ends_at': endsAt.toUtc().toIso8601String(),
      'p_show_when_exhausted': showWhenExhausted,
      'p_image_path': imagePath,
    });
    return id.toString();
  }

  Future<void> createCompleteContest({required String title, required String description,
    required DateTime startsAt, required DateTime endsAt, required bool showWhenExhausted,
    required String imagePath, required List<Map<String, dynamic>> groups}) async {
    await _db.rpc('ht_prize_create_complete_contest_v1', params: {
      'p_store_id': await _storeId(), 'p_title': title.trim(), 'p_description': description.trim(),
      'p_starts_at': startsAt.toUtc().toIso8601String(), 'p_ends_at': endsAt.toUtc().toIso8601String(),
      'p_show_when_exhausted': showWhenExhausted, 'p_image_path': imagePath, 'p_groups': groups,
    });
  }

  Future<String> uploadContestImage(Uint8List bytes, String extension) async {
    final storeId = await _storeId();
    final ext = extension.toLowerCase();
    if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(ext) || bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw ArgumentError('INVALID_CONTEST_IMAGE');
    }
    final path = '$storeId/contests/${DateTime.now().microsecondsSinceEpoch}.$ext';
    await _db.storage.from('product-images').uploadBinary(path, bytes,
      fileOptions: FileOptions(upsert: false, contentType: ext == 'png' ? 'image/png' : ext == 'webp' ? 'image/webp' : 'image/jpeg'));
    return path;
  }

  Future<void> updateContestImage(String contestId, String path) async {
    await _db.rpc('ht_prize_set_contest_image', params: {'p_contest_id': contestId, 'p_image_path': path});
  }

  Future<void> archiveContest(String contestId) async {
    await _db.rpc('ht_prize_delete_unused_contest_v2', params: {'p_contest_id': contestId});
  }

  Future<List<Map<String, dynamic>>> contestStats(String contestId) async {
    final result = await _db.rpc('ht_prize_stats_v2', params: {'p_contest_id': contestId});
    return List<Map<String, dynamic>>.from(result as List);
  }

  Future<List<Map<String, dynamic>>> winners(String contestId, String groupId, String state, int offset) async {
    final result = await _db.rpc('ht_prize_winners_v1', params: {
      'p_contest_id': contestId, 'p_group_id': groupId, 'p_state': state,
      'p_limit': 50, 'p_offset': offset,
    });
    return List<Map<String, dynamic>>.from(result as List);
  }

  Future<void> extendContest(String contestId, DateTime end) async {
    await _db.rpc('ht_prize_extend_contest', params: {'p_contest_id': contestId, 'p_ends_at': end.toUtc().toIso8601String()});
  }

  Future<List<Map<String, dynamic>>> listGroups(String contestId) async {
    final contests = await listContests();
    if (!contests.any((c) => c['id']?.toString() == contestId)) {
      throw StateError('CONTEST_NOT_OWNED');
    }
    final rows = await _db.from('ht_prize_groups')
        .select('id,contest_id,title,prize_type,discount_value,min_paid_subtotal')
        .eq('contest_id', contestId).order('created_at');
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<String> createPrizeGroup({required String contestId,
    required String title, required String prizeType,
    num? discountValue, num minimumPaidSubtotal = 0}) async {
    if (!{'free_products','fixed_discount','percent_discount'}.contains(prizeType)) {
      throw ArgumentError.value(prizeType, 'prizeType');
    }
    final id = await _db.rpc('ht_prize_create_group', params: {
      'p_contest_id': contestId, 'p_title': title.trim(),
      'p_prize_type': prizeType, 'p_discount_value': discountValue,
      'p_min_paid_subtotal': minimumPaidSubtotal,
    });
    return id.toString();
  }

  /// Read-only, store-scoped product selector for free-prize configuration.
  Future<List<Map<String, dynamic>>> listStoreProducts() async {
    final storeId = await _storeId();
    final rows = await _db.from('products')
        .select('id,name')
        .eq('store_id', storeId)
        .order('name')
        .limit(500);
    return List<Map<String, dynamic>>.from(rows);
  }

  /// Only variants belonging to a product owned by the current store.
  Future<List<Map<String, dynamic>>> listStoreProductVariants(String productId) async {
    final storeId = await _storeId();
    final product = await _db.from('products')
        .select('id').eq('id', productId).eq('store_id', storeId).maybeSingle();
    if (product == null) throw StateError('PRODUCT_NOT_OWNED');
    final rows = await _db.from('product_variants')
        .select().eq('product_id', productId).order('sort_order').order('created_at');
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<String> addFreeProduct({required String groupId,
    required String productId, String? variantId, required int quantity}) async {
    if (quantity < 1) throw ArgumentError.value(quantity, 'quantity');
    final id = await _db.rpc('ht_prize_add_group_product', params: {
      'p_group_id': groupId, 'p_product_id': productId,
      'p_variant_id': variantId, 'p_quantity': quantity,
    });
    return id.toString();
  }

  Future<List<Map<String, dynamic>>> issueCodes({required String contestId,
    required String groupId, required int count, int maxRedemptions = 1,
    String? label, DateTime? activatesAt}) async {
    if (count < 1 || count > 1000 || maxRedemptions < 1 || maxRedemptions > 100000) throw ArgumentError('Invalid batch settings');
    final result = await _db.rpc('ht_prize_issue_batch', params: {
      'p_contest_id': contestId, 'p_group_id': groupId,
      'p_count': count, 'p_max_redemptions': maxRedemptions,
      'p_label': label,
      'p_activates_at': activatesAt?.toUtc().toIso8601String(),
    });
    return List<Map<String, dynamic>>.from(result as List);
  }
}
