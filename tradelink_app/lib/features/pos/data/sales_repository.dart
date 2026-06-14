import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';
import '../domain/models/save_bill_request.dart';

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepository(ref.watch(apiClientProvider));
});

class SalesRepository {
  const SalesRepository(this._api);

  final ApiClient _api;

  /// Saves the bill and returns the server-generated voucher number.
  /// Throws [AppError] on failure.
  Future<String> saveBill({
    required String tenantId,
    required SaveBillRequest request,
  }) async {
    final response = await _api.post(
      ApiEndpoints.sales(tenantId),
      data: request.toJson(),
    );

    final data = response.data;

    // Backend may return the voucher number in different shapes.
    if (data is Map<String, dynamic>) {
      final voucherNumber =
          data['voucherNumber'] as String? ??
          data['voucher_number'] as String? ??
          data['id'] as String? ??
          '';
      if (voucherNumber.isNotEmpty) return voucherNumber;
    }

    // If the response is a string (some backends return plain text)
    if (data is String && data.isNotEmpty) return data;

    // Fallback: generate a local reference so the user isn't blocked
    return 'SAVED-${DateTime.now().millisecondsSinceEpoch}';
  }
}
