import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../domain/models/branch_sales_item.dart';

// ─── State ────────────────────────────────────────────────────────────────────

class BranchSalesState {
  const BranchSalesState({
    this.items = const [],
    this.isLoading = false,
    this.error,
  });

  final List<BranchSalesItem> items;
  final bool isLoading;
  final String? error;

  double get grandTotal => items.fold(0, (s, i) => s + i.totalSales);
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class BranchSalesNotifier extends StateNotifier<BranchSalesState> {
  BranchSalesNotifier(this._api, this._tenantId, this._allowedCodes)
      : super(const BranchSalesState());

  final ApiClient _api;
  final String _tenantId;
  // Upper-cased branch codes the user is permitted to see. Empty = unrestricted.
  final Set<String> _allowedCodes;

  Future<void> load() async {
    if (_tenantId.isEmpty) return;
    state = const BranchSalesState(isLoading: true);
    try {
      final response = await _api.get(ApiEndpoints.branchwiseToday(_tenantId));
      final data = response.data;
      List<BranchSalesItem> items = const [];
      if (data is List) {
        items = data
            .map((e) => BranchSalesItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } else if (data is Map && data.containsKey('data') && data['data'] is List) {
        items = (data['data'] as List)
            .map((e) => BranchSalesItem.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (_allowedCodes.isNotEmpty) {
        items = items
            .where((i) => _allowedCodes.contains(i.branchCode.toUpperCase()))
            .toList();
      }
      state = BranchSalesState(items: items);
    } catch (e) {
      state = BranchSalesState(
        error: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }
}

// ─── Provider ─────────────────────────────────────────────────────────────────

final branchSalesProvider =
    StateNotifierProvider<BranchSalesNotifier, BranchSalesState>((ref) {
  final api = ref.watch(apiClientProvider);
  final auth = ref.watch(authNotifierProvider);
  final tenantId = auth.user?.tenancyId ?? '';
  final allowedCodes = auth.branches
      .map((b) => b.branchCode.toUpperCase())
      .toSet();
  return BranchSalesNotifier(api, tenantId, allowedCodes);
});
