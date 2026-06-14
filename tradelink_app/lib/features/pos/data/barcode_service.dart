import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/error/app_error.dart';
import '../domain/models/item_with_stock.dart';
import '../presentation/providers/item_search_provider.dart';
import 'item_repository.dart';

final barcodeServiceProvider = Provider<BarcodeService>((ref) {
  return BarcodeService(ref.watch(itemRepositoryProvider));
});

/// Resolves a scanned barcode string to an [ItemWithStock] using the
/// item-search API. Prefers an exact barcode field match; falls back to
/// the first result if none match exactly.
class BarcodeService {
  const BarcodeService(this._repo);

  final ItemRepository _repo;

  Future<ItemWithStock?> lookup({
    required String tenantId,
    required String barcode,
    required String branchCode,
  }) async {
    if (barcode.trim().isEmpty) return null;

    final List<ItemWithStock> results;
    try {
      if (branchCode.isNotEmpty) {
        results = await _repo.searchItemsWithStock(
          tenantId: tenantId,
          query: barcode.trim(),
          branchCode: branchCode,
          size: 10,
        );
      } else {
        results = await _repo.searchItems(
          tenantId: tenantId,
          query: barcode.trim(),
          size: 10,
        );
      }
    } on AppError {
      rethrow;
    }

    if (results.isEmpty) return null;

    // Prefer exact barcode field match
    final exact = results.where((i) => i.barcode == barcode).firstOrNull;
    return exact ?? results.first;
  }
}
