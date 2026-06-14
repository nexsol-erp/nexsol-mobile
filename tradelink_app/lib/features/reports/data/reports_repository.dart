import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../shared/models/api_response.dart';
import '../domain/models/branch_inventory_item.dart';
import '../domain/models/cash_collection_item.dart';
import '../domain/models/report_filter.dart';
import '../domain/models/sales_report_item.dart';
import '../domain/models/stock_report_item.dart';

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepository(ref.watch(apiClientProvider));
});

class ReportsRepository {
  const ReportsRepository(this._api);

  final ApiClient _api;

  Future<PageResponse<SalesReportItem>> fetchSalesReport({
    required String tenantId,
    required ReportFilter filter,
  }) async {
    final response = await _api.get(
      ApiEndpoints.itemSalesReport(tenantId),
      queryParameters: filter.toItemSalesQueryParams(),
    );
    return _parsePage(response.data, SalesReportItem.fromJson);
  }

  Future<PageResponse<StockReportItem>> fetchStockReport({
    required String tenantId,
    required ReportFilter filter,
  }) async {
    final response = await _api.get(
      ApiEndpoints.branchStock(tenantId),
      queryParameters: filter.toBranchStockQueryParams(),
    );
    return _parsePage(response.data, StockReportItem.fromJson);
  }

  Future<PageResponse<CashCollectionItem>> fetchCashCollection({
    required String tenantId,
    required ReportFilter filter,
  }) async {
    final response = await _api.get(
      ApiEndpoints.salesSummary(tenantId),
      queryParameters: filter.toSalesSummaryQueryParams(),
    );
    return _parsePage(response.data, CashCollectionItem.fromJson);
  }

  Future<List<BranchInventoryItem>> fetchBranchInventoryLedger({
    required String tenantId,
    required String branchCode,
    required DateTime date,
  }) async {
    final response = await _api.get(
      ApiEndpoints.branchInventoryLedger(tenantId),
      queryParameters: {
        'branchCode': branchCode,
        'txnDate': '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      },
    );
    return _parseList(response.data, BranchInventoryItem.fromJson);
  }

  // Handles three common backend shapes: PageResponse, flat List, ApiResponse<List>
  PageResponse<T> _parsePage<T>(
    dynamic data,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (data is Map<String, dynamic>) {
      final inner = data.containsKey('data') ? data['data'] : data;
      if (inner is Map<String, dynamic> && inner.containsKey('content')) {
        return PageResponse.fromJson(inner, fromJson);
      }
      if (inner is List) {
        return _fromList(inner, fromJson);
      }
    }
    if (data is List) {
      return _fromList(data, fromJson);
    }
    return PageResponse<T>(
      content: const [],
      totalElements: 0,
      totalPages: 0,
      number: 0,
      size: 20,
    );
  }

  List<T> _parseList<T>(
    dynamic data,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (data is List) {
      return data.map((e) => fromJson(e as Map<String, dynamic>)).toList();
    }
    if (data is Map<String, dynamic>) {
      final inner = data.containsKey('data') ? data['data'] : data;
      if (inner is List) {
        return inner.map((e) => fromJson(e as Map<String, dynamic>)).toList();
      }
    }
    return const [];
  }

  PageResponse<T> _fromList<T>(
    List<dynamic> list,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final items =
        list.map((e) => fromJson(e as Map<String, dynamic>)).toList();
    return PageResponse<T>(
      content: items,
      totalElements: items.length,
      totalPages: 1,
      number: 0,
      size: items.length,
    );
  }
}
