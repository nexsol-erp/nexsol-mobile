import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../data/item_repository.dart';
import '../../domain/models/item_with_stock.dart';

// ─── Repository provider ──────────────────────────────────────────────────────

final itemRepositoryProvider = Provider<ItemRepository>((ref) {
  return ItemRepository(ref.watch(apiClientProvider));
});

// ─── Search state ─────────────────────────────────────────────────────────────

final itemSearchProvider = StateNotifierProvider.autoDispose<
    ItemSearchNotifier, AsyncValue<List<ItemWithStock>>>((ref) {
  final repo = ref.watch(itemRepositoryProvider);
  final auth = ref.watch(authNotifierProvider);
  return ItemSearchNotifier(
    repository: repo,
    tenantId: auth.user?.tenancyId ?? '',
    branchCode: auth.defaultBranch?.branchCode,
  );
});

class ItemSearchNotifier
    extends StateNotifier<AsyncValue<List<ItemWithStock>>> {
  ItemSearchNotifier({
    required this.repository,
    required this.tenantId,
    required this.branchCode,
  }) : super(const AsyncValue.data([]));

  final ItemRepository repository;
  final String tenantId;
  final String? branchCode;
  Timer? _debounce;

  void search(String query) {
    _debounce?.cancel();
    if (query.trim().length < 2) {
      state = const AsyncValue.data([]);
      return;
    }
    state = const AsyncValue.loading();
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      try {
        final List<ItemWithStock> results;
        if (branchCode != null && branchCode!.isNotEmpty) {
          results = await repository.searchItemsWithStock(
            tenantId: tenantId,
            query: query.trim(),
            branchCode: branchCode!,
          );
        } else {
          results = await repository.searchItems(
            tenantId: tenantId,
            query: query.trim(),
          );
        }
        if (mounted) state = AsyncValue.data(results);
      } catch (e, st) {
        if (mounted) state = AsyncValue.error(e, st);
      }
    });
  }

  void clear() {
    _debounce?.cancel();
    state = const AsyncValue.data([]);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
