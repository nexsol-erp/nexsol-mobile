import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../features/pos/domain/models/item_with_stock.dart';
import '../../../shared/models/api_response.dart';

class ItemCreateService {
  ItemCreateService(this._api);

  final ApiClient _api;

  /// Searches for an item whose barcode exactly matches [barcode].
  /// Returns null if not found or if lookup fails.
  Future<ItemWithStock?> findByBarcode({
    required String tenantId,
    required String branchCode,
    required String barcode,
  }) async {
    final response = await _api.get(
      ApiEndpoints.itemSearchWithStock(tenantId),
      queryParameters: {
        'query': barcode,
        'branchCode': branchCode,
        'page': 0,
        'size': 10,
      },
    );
    final page = PageResponse.fromJson(response.jsonData, ItemWithStock.fromJson);
    return page.content.where((i) => i.barcode == barcode).firstOrNull;
  }

  /// Creates a new item master record.
  /// Returns the new item's ID.
  Future<String> createItem({
    required String tenantId,
    required String itemName,
    String? barcode,
    double? standardPrice,
    String? unitName,
    double? taxRate,
  }) async {
    // Generate UUID here so we can set both `id` and `itemId` to the same
    // value — the DB stores them in separate columns and other parts of the
    // system rely on item_id matching id.
    final generatedId = _generateUuid();

    final response = await _api.post<Map<String, dynamic>>(
      ApiEndpoints.createItem(tenantId),
      data: {
        'id': generatedId,
        'itemId': generatedId,
        'itemName': itemName,
        if (barcode != null && barcode.isNotEmpty) 'barcode': barcode,
        if (standardPrice != null) 'standardPrice': standardPrice,
        if (unitName != null && unitName.isNotEmpty) 'unitName': unitName,
        if (taxRate != null) 'taxRate': taxRate,
      },
    );
    final data = response.data;
    if (data == null) throw Exception('Empty response from server when creating item');
    // Use itemId (item_mst.item_id column), not id (primary key).
    return (data['itemId'] as String?) ?? generatedId;
  }

  /// Records an opening batch / initial stock entry for a newly created item.
  Future<void> createBatch({
    required String tenantId,
    required String branchCode,
    required String itemId,
    String? barcode,
    String? unitName,
    String? batchCode,
    double qtyIn = 0,
    double? standardPrice,
    double? taxRate,
    String? expiryDate,
  }) async {
    final now = DateTime.now();
    final today = now.toIso8601String().substring(0, 10);
    final stamp = now.toIso8601String().replaceAll(RegExp(r'[:\-T.]'), '').substring(0, 14);
    final voucherNumber = 'SCAN-$stamp';

    await _api.post(
      ApiEndpoints.itemBatchUpload(tenantId, branchCode),
      data: {
        'itembatchmst': [
          {
            'id': _generateUuid(),
            'item_id': itemId,
            if (barcode != null && barcode.isNotEmpty) 'barcode': barcode,
            if (unitName != null && unitName.isNotEmpty) 'unit_name': unitName,
            'branch_code': branchCode,
            if (batchCode != null && batchCode.isNotEmpty) 'batch_code': batchCode,
            'store': 'MAIN',
            'voucher_number': voucherNumber,
            'voucher_type': 'PHSTOCK',
            'qty_in': qtyIn,
            'qty_out': 0,
            'rate': standardPrice ?? 0.0,
            'standard_price': standardPrice ?? 0.0,
            'tax_rate': taxRate ?? 0.0,
            'voucher_date': today,
            if (expiryDate != null && expiryDate.isNotEmpty) 'expiry': expiryDate,
          }
        ],
      },
    );
  }

  static String _generateUuid() {
    final rand = Random.secure();
    final b = List.generate(16, (_) => rand.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }
}

final itemCreateServiceProvider = Provider<ItemCreateService>((ref) {
  return ItemCreateService(ref.watch(apiClientProvider));
});
