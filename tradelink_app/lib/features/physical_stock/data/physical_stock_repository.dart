import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';
import '../domain/models/physical_stock_line.dart';

final physicalStockRepositoryProvider = Provider<PhysicalStockRepository>((ref) {
  return PhysicalStockRepository(ref.watch(apiClientProvider));
});

class PhysicalStockRepository {
  const PhysicalStockRepository(this._api);

  final ApiClient _api;

  /// Submits each line as a separate stock-correction POST.
  Future<void> submitCorrection({
    required String tenantId,
    required String branchCode,
    required List<PhysicalStockLine> lines,
  }) async {
    for (final line in lines) {
      await _api.post(
        ApiEndpoints.stockCorrection(tenantId),
        data: {
          'branchCode': branchCode,
          'itemId': line.itemId,
          'batchNo': line.batchNo,
          'systemQty': line.systemQty,
          'physicalQty': line.physicalQty,
          'differenceQty': line.differenceQty,
        },
      );
    }
  }
}
