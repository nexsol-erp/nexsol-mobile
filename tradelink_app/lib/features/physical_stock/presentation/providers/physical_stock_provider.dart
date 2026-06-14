import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/error/app_error.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../data/physical_stock_repository.dart';
import '../../domain/models/physical_stock_line.dart';

// ─── Submit status ────────────────────────────────────────────────────────────

enum PhysicalStockStatus { idle, submitting, success, error }

// ─── State ────────────────────────────────────────────────────────────────────

class PhysicalStockState {
  const PhysicalStockState({
    this.lines = const [],
    this.status = PhysicalStockStatus.idle,
    this.error,
  });

  final List<PhysicalStockLine> lines;
  final PhysicalStockStatus status;
  final String? error;

  bool get isEmpty => lines.isEmpty;
  bool get isSubmitting => status == PhysicalStockStatus.submitting;
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class PhysicalStockNotifier extends StateNotifier<PhysicalStockState> {
  PhysicalStockNotifier(this._repo, this._tenantId, this._branchCode)
      : super(const PhysicalStockState());

  final PhysicalStockRepository _repo;
  final String _tenantId;
  final String _branchCode;

  void addItem({
    required String itemId,
    required String itemName,
    required String unitName,
    required double systemQty,
  }) {
    // Prevent duplicates
    if (state.lines.any((l) => l.itemId == itemId)) return;
    final line = PhysicalStockLine(
      itemId: itemId,
      itemName: itemName,
      unitName: unitName,
      systemQty: systemQty,
      physicalQty: systemQty, // default to system qty so diff starts at 0
    );
    state = PhysicalStockState(lines: [...state.lines, line]);
  }

  void updatePhysicalQty(String itemId, double qty) {
    final updated = state.lines
        .map((l) => l.itemId == itemId ? l.copyWith(physicalQty: qty) : l)
        .toList();
    state = PhysicalStockState(lines: updated);
  }

  void removeLine(String itemId) {
    state = PhysicalStockState(
      lines: state.lines.where((l) => l.itemId != itemId).toList(),
    );
  }

  void reset() => state = const PhysicalStockState();

  Future<void> submit() async {
    if (state.isEmpty || state.isSubmitting) return;
    if (_tenantId.isEmpty || _branchCode.isEmpty) {
      state = PhysicalStockState(
        lines: state.lines,
        status: PhysicalStockStatus.error,
        error: 'No branch selected. Please select a branch first.',
      );
      return;
    }

    state = PhysicalStockState(
      lines: state.lines,
      status: PhysicalStockStatus.submitting,
    );

    try {
      await _repo.submitCorrection(
        tenantId: _tenantId,
        branchCode: _branchCode,
        lines: state.lines,
      );
      state = PhysicalStockState(
        lines: state.lines,
        status: PhysicalStockStatus.success,
      );
    } on AppError catch (e) {
      state = PhysicalStockState(
        lines: state.lines,
        status: PhysicalStockStatus.error,
        error: e.message,
      );
    } catch (e) {
      state = PhysicalStockState(
        lines: state.lines,
        status: PhysicalStockStatus.error,
        error: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }
}

// ─── Provider ─────────────────────────────────────────────────────────────────

final physicalStockProvider =
    StateNotifierProvider.autoDispose<PhysicalStockNotifier, PhysicalStockState>(
        (ref) {
  final repo = ref.watch(physicalStockRepositoryProvider);
  final auth = ref.watch(authNotifierProvider);
  final tenantId = auth.user?.tenancyId ?? '';
  final branchCode = auth.defaultBranch?.branchCode ?? '';
  return PhysicalStockNotifier(repo, tenantId, branchCode);
});
