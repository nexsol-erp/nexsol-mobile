import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../shared/models/api_response.dart';
import '../domain/models/item_with_stock.dart';

class ItemRepository {
  const ItemRepository(this._api);

  final ApiClient _api;

  Future<List<ItemWithStock>> searchItemsWithStock({
    required String tenantId,
    required String query,
    required String branchCode,
    int page = 0,
    int size = 20,
  }) async {
    final response = await _api.get(
      ApiEndpoints.itemSearchWithStock(tenantId),
      queryParameters: {
        'query': query,
        'branchCode': branchCode,
        'page': page,
        'size': size,
      },
    );
    final pageResp = PageResponse.fromJson(
      response.jsonData,
      ItemWithStock.fromJson,
    );
    return pageResp.content;
  }

  Future<List<ItemWithStock>> searchItems({
    required String tenantId,
    required String query,
    int page = 0,
    int size = 20,
  }) async {
    final response = await _api.get(
      ApiEndpoints.itemSearch(tenantId),
      queryParameters: {
        'query': query,
        'page': page,
        'size': size,
      },
    );
    final pageResp = PageResponse.fromJson(
      response.jsonData,
      ItemWithStock.fromJson,
    );
    return pageResp.content;
  }
}
