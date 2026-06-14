import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../core/storage/storage_service.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';
import '../domain/models/receipt_mode.dart';

final receiptModesRepositoryProvider = Provider<ReceiptModesRepository>((ref) {
  return ReceiptModesRepository(
    ref.watch(apiClientProvider),
    ref.watch(storageServiceProvider),
  );
});

class ReceiptModesRepository {
  const ReceiptModesRepository(this._api, this._storage);

  final ApiClient _api;
  final StorageService _storage;

  /// Returns cached modes immediately, then fetches fresh ones from the server.
  List<ReceiptMode> getCached() {
    final raw = _storage.getReceiptModes();
    if (raw == null || raw.isEmpty) return ReceiptMode.defaults;
    return raw.map(ReceiptMode.fromJson).toList();
  }

  /// Fetches receipt modes from the backend and caches the result.
  /// Falls back to [ReceiptMode.defaults] on any error or empty response.
  Future<List<ReceiptMode>> fetch(String tenantId) async {
    try {
      final response = await _api.get(
        ApiEndpoints.receiptModes(tenantId),
      );
      final data = response.data;

      List<dynamic> rawList;
      if (data is List) {
        rawList = data;
      } else if (data is String) {
        final decoded = jsonDecode(data);
        rawList = decoded is List ? decoded : [];
      } else if (data is Map) {
        final inner = data['data'] ?? data['modes'] ?? data['content'];
        rawList = inner is List ? inner : [];
      } else {
        rawList = [];
      }

      if (rawList.isEmpty) return ReceiptMode.defaults;

      final modes = rawList
          .whereType<Map<String, dynamic>>()
          .map(ReceiptMode.fromJson)
          .where((m) => m.code.isNotEmpty)
          .toList();

      if (modes.isEmpty) return ReceiptMode.defaults;

      await _storage.saveReceiptModes(modes.map((m) => m.toJson()).toList());
      return modes;
    } catch (_) {
      return ReceiptMode.defaults;
    }
  }
}
