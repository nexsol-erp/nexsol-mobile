import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../data/receipt_modes_repository.dart';
import '../../domain/models/receipt_mode.dart';

/// Provides the list of receipt modes — returns cache instantly, refreshes in background.
final receiptModesProvider =
    StateNotifierProvider<ReceiptModesNotifier, List<ReceiptMode>>((ref) {
  final repo = ref.watch(receiptModesRepositoryProvider);
  final tenantId =
      ref.watch(authNotifierProvider.select((s) => s.user?.tenancyId ?? ''));
  return ReceiptModesNotifier(repo, tenantId);
});

class ReceiptModesNotifier extends StateNotifier<List<ReceiptMode>> {
  ReceiptModesNotifier(this._repo, this._tenantId)
      : super(_repo.getCached()) {
    _refresh();
  }

  final ReceiptModesRepository _repo;
  final String _tenantId;

  Future<void> _refresh() async {
    if (_tenantId.isEmpty) return;
    final fresh = await _repo.fetch(_tenantId);
    if (mounted) state = fresh;
  }
}
