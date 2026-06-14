import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/error/app_error.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../data/reports_repository.dart';
import '../../domain/models/branch_inventory_item.dart';
import '../../domain/models/cash_collection_item.dart';
import '../../domain/models/report_filter.dart';
import '../../domain/models/sales_report_item.dart';
import '../../domain/models/stock_report_item.dart';
// ─── Sales Report (Item Sales) ─────────────────────────────────────────────────

class SalesReportState {
  const SalesReportState({
    this.items = const [],
    this.filter,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.totalElements = 0,
    this.hasMore = false,
    this.grandTotal = 0.0,
  });

  final List<SalesReportItem> items;
  final ReportFilter? filter;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final int totalElements;
  final bool hasMore;
  final double grandTotal;
}

class SalesReportNotifier extends StateNotifier<SalesReportState> {
  SalesReportNotifier(this._repo, this._tenantId) : super(const SalesReportState());

  final ReportsRepository _repo;
  final String _tenantId;

  Future<void> load(ReportFilter filter) async {
    state = SalesReportState(filter: filter, isLoading: true);
    try {
      final page = await _repo.fetchSalesReport(
        tenantId: _tenantId,
        filter: filter.resetPage(),
      );
      state = SalesReportState(
        items: page.content,
        filter: filter.resetPage(),
        totalElements: page.totalElements,
        hasMore: page.hasMore,
        grandTotal: page.content.fold(0, (s, i) => s + i.totalSales),
      );
    } catch (e) {
      state = SalesReportState(filter: filter, error: _msg(e));
    }
  }

  Future<void> loadMore() async {
    final current = state;
    if (!current.hasMore || current.isLoadingMore || current.filter == null) return;
    final nextFilter = current.filter!.nextPage();
    state = SalesReportState(
      items: current.items,
      filter: nextFilter,
      totalElements: current.totalElements,
      hasMore: current.hasMore,
      grandTotal: current.grandTotal,
      isLoadingMore: true,
    );
    try {
      final page = await _repo.fetchSalesReport(tenantId: _tenantId, filter: nextFilter);
      final merged = [...current.items, ...page.content];
      state = SalesReportState(
        items: merged,
        filter: nextFilter,
        totalElements: page.totalElements,
        hasMore: page.hasMore,
        grandTotal: merged.fold(0, (s, i) => s + i.totalSales),
      );
    } catch (e) {
      state = SalesReportState(
        items: current.items,
        filter: current.filter,
        totalElements: current.totalElements,
        hasMore: current.hasMore,
        grandTotal: current.grandTotal,
        error: _msg(e),
      );
    }
  }
}

final salesReportProvider =
    StateNotifierProvider.autoDispose<SalesReportNotifier, SalesReportState>((ref) {
  final repo = ref.watch(reportsRepositoryProvider);
  final tenantId = ref.watch(authNotifierProvider.select((s) => s.user?.tenancyId ?? ''));
  return SalesReportNotifier(repo, tenantId);
});

// ─── Stock Report (Branch Stock) ───────────────────────────────────────────────

class StockReportState {
  const StockReportState({
    this.items = const [],
    this.filter,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.totalElements = 0,
    this.hasMore = false,
  });

  final List<StockReportItem> items;
  final ReportFilter? filter;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final int totalElements;
  final bool hasMore;
}

class StockReportNotifier extends StateNotifier<StockReportState> {
  StockReportNotifier(this._repo, this._tenantId) : super(const StockReportState());

  final ReportsRepository _repo;
  final String _tenantId;

  Future<void> load(ReportFilter filter) async {
    state = StockReportState(filter: filter, isLoading: true);
    try {
      final page = await _repo.fetchStockReport(
        tenantId: _tenantId,
        filter: filter.resetPage(),
      );
      state = StockReportState(
        items: page.content,
        filter: filter.resetPage(),
        totalElements: page.totalElements,
        hasMore: page.hasMore,
      );
    } catch (e) {
      state = StockReportState(filter: filter, error: _msg(e));
    }
  }

  Future<void> loadMore() async {
    final current = state;
    if (!current.hasMore || current.isLoadingMore || current.filter == null) return;
    final nextFilter = current.filter!.nextPage();
    state = StockReportState(
      items: current.items,
      filter: nextFilter,
      totalElements: current.totalElements,
      hasMore: current.hasMore,
      isLoadingMore: true,
    );
    try {
      final page = await _repo.fetchStockReport(tenantId: _tenantId, filter: nextFilter);
      state = StockReportState(
        items: [...current.items, ...page.content],
        filter: nextFilter,
        totalElements: page.totalElements,
        hasMore: page.hasMore,
      );
    } catch (e) {
      state = StockReportState(
        items: current.items,
        filter: current.filter,
        totalElements: current.totalElements,
        hasMore: current.hasMore,
        error: _msg(e),
      );
    }
  }
}

final stockReportProvider =
    StateNotifierProvider.autoDispose<StockReportNotifier, StockReportState>((ref) {
  final repo = ref.watch(reportsRepositoryProvider);
  final tenantId = ref.watch(authNotifierProvider.select((s) => s.user?.tenancyId ?? ''));
  return StockReportNotifier(repo, tenantId);
});

// ─── Sales Summary (Cash Collection) ──────────────────────────────────────────

class CashCollectionState {
  const CashCollectionState({
    this.items = const [],
    this.filter,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.totalElements = 0,
    this.hasMore = false,
    this.grandTotal = 0.0,
  });

  final List<CashCollectionItem> items;
  final ReportFilter? filter;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final int totalElements;
  final bool hasMore;
  final double grandTotal;
}

class CashCollectionNotifier extends StateNotifier<CashCollectionState> {
  CashCollectionNotifier(this._repo, this._tenantId) : super(const CashCollectionState());

  final ReportsRepository _repo;
  final String _tenantId;

  Future<void> load(ReportFilter filter) async {
    state = CashCollectionState(filter: filter, isLoading: true);
    try {
      final page = await _repo.fetchCashCollection(
        tenantId: _tenantId,
        filter: filter.resetPage(),
      );
      state = CashCollectionState(
        items: page.content,
        filter: filter.resetPage(),
        totalElements: page.totalElements,
        hasMore: page.hasMore,
        grandTotal: page.content.fold(0, (s, i) => s + i.totalAmount),
      );
    } catch (e) {
      state = CashCollectionState(filter: filter, error: _msg(e));
    }
  }

  Future<void> loadMore() async {
    final current = state;
    if (!current.hasMore || current.isLoadingMore || current.filter == null) return;
    final nextFilter = current.filter!.nextPage();
    state = CashCollectionState(
      items: current.items,
      filter: nextFilter,
      totalElements: current.totalElements,
      hasMore: current.hasMore,
      grandTotal: current.grandTotal,
      isLoadingMore: true,
    );
    try {
      final page = await _repo.fetchCashCollection(tenantId: _tenantId, filter: nextFilter);
      final merged = [...current.items, ...page.content];
      state = CashCollectionState(
        items: merged,
        filter: nextFilter,
        totalElements: page.totalElements,
        hasMore: page.hasMore,
        grandTotal: merged.fold(0, (s, i) => s + i.totalAmount),
      );
    } catch (e) {
      state = CashCollectionState(
        items: current.items,
        filter: current.filter,
        totalElements: current.totalElements,
        hasMore: current.hasMore,
        grandTotal: current.grandTotal,
        error: _msg(e),
      );
    }
  }
}

final cashCollectionProvider =
    StateNotifierProvider.autoDispose<CashCollectionNotifier, CashCollectionState>((ref) {
  final repo = ref.watch(reportsRepositoryProvider);
  final tenantId = ref.watch(authNotifierProvider.select((s) => s.user?.tenancyId ?? ''));
  return CashCollectionNotifier(repo, tenantId);
});

// ─── Branch Inventory Ledger ───────────────────────────────────────────────────

class BranchInventoryState {
  const BranchInventoryState({
    this.groups = const [],
    this.date,
    this.branchCode,
    this.isLoading = false,
    this.error,
  });

  final List<BranchInventoryGroup> groups;
  final DateTime? date;
  final String? branchCode;
  final bool isLoading;
  final String? error;
}

class BranchInventoryNotifier extends StateNotifier<BranchInventoryState> {
  BranchInventoryNotifier(this._repo, this._tenantId)
      : super(const BranchInventoryState());

  final ReportsRepository _repo;
  final String _tenantId;

  Future<void> load({required DateTime date, required String branchCode}) async {
    state = BranchInventoryState(date: date, branchCode: branchCode, isLoading: true);
    try {
      final items = await _repo.fetchBranchInventoryLedger(
        tenantId: _tenantId,
        branchCode: branchCode,
        date: date,
      );
      state = BranchInventoryState(
        groups: BranchInventoryGroup.groupFrom(items),
        date: date,
        branchCode: branchCode,
      );
    } catch (e) {
      state = BranchInventoryState(date: date, branchCode: branchCode, error: _msg(e));
    }
  }
}

final branchInventoryProvider =
    StateNotifierProvider.autoDispose<BranchInventoryNotifier, BranchInventoryState>(
        (ref) {
  final repo = ref.watch(reportsRepositoryProvider);
  final tenantId = ref.watch(authNotifierProvider.select((s) => s.user?.tenancyId ?? ''));
  return BranchInventoryNotifier(repo, tenantId);
});

// ─── Helpers ───────────────────────────────────────────────────────────────────

String _msg(Object e) {
  if (e is AppError) return e.message;
  return e.toString().replaceAll('Exception: ', '');
}
