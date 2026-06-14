import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/error/app_error.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../data/sales_repository.dart';
import '../../domain/models/cart_item.dart';
import '../../domain/models/item_with_stock.dart';
import '../../domain/models/save_bill_request.dart';

// ─── Provider ─────────────────────────────────────────────────────────────────

final cartProvider =
    StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier(ref.watch(salesRepositoryProvider));
});

// ─── Save status ──────────────────────────────────────────────────────────────

enum SaveStatus { idle, saving, saved, error }

// ─── State ────────────────────────────────────────────────────────────────────

class CartState {
  const CartState({
    this.items = const [],
    this.paymentMode = 'CASH',
    this.customerName,
    this.customerMobile,
    this.saveStatus = SaveStatus.idle,
    this.savedBill,
    this.saveError,
  });

  final List<CartItem> items;
  final String paymentMode;
  final String? customerName;
  final String? customerMobile;
  final SaveStatus saveStatus;
  final SavedBillResult? savedBill;
  final String? saveError;

  // ─── Computed totals ────────────────────────────────────────────────────────

  double get subtotal => items.fold(0, (s, i) => s + i.taxableAmount);
  double get totalTax => items.fold(0, (s, i) => s + i.taxAmount);
  double get totalDiscount => items.fold(0, (s, i) => s + i.discountAmount);
  double get grandTotal => subtotal + totalTax;
  int get itemCount => items.length;
  bool get isEmpty => items.isEmpty;
  bool get isSaving => saveStatus == SaveStatus.saving;
  bool get isSaved => saveStatus == SaveStatus.saved;

  CartState copyWith({
    List<CartItem>? items,
    String? paymentMode,
    String? customerName,
    String? customerMobile,
    SaveStatus? saveStatus,
    SavedBillResult? savedBill,
    String? saveError,
    bool clearSavedBill = false,
    bool clearSaveError = false,
  }) =>
      CartState(
        items: items ?? this.items,
        paymentMode: paymentMode ?? this.paymentMode,
        customerName: customerName ?? this.customerName,
        customerMobile: customerMobile ?? this.customerMobile,
        saveStatus: saveStatus ?? this.saveStatus,
        savedBill: clearSavedBill ? null : (savedBill ?? this.savedBill),
        saveError:
            clearSaveError ? null : (saveError ?? this.saveError),
      );
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier(this._salesRepo) : super(const CartState());

  final SalesRepository _salesRepo;

  // ─── Item management ────────────────────────────────────────────────────────

  /// Adds [item]; increments qty if it already exists in the cart.
  void addItem(ItemWithStock item) {
    final idx = state.items.indexWhere((i) => i.itemId == item.id);
    if (idx >= 0) {
      final updated = List<CartItem>.from(state.items);
      updated[idx] = updated[idx].copyWith(qty: updated[idx].qty + 1);
      state = state.copyWith(items: updated);
    } else {
      state = state.copyWith(items: [...state.items, item.toCartItem()]);
    }
  }

  void incrementQty(String itemId) => _adjustQty(itemId, 1);
  void decrementQty(String itemId) => _adjustQty(itemId, -1);

  void _adjustQty(String itemId, double delta) {
    final updated = List<CartItem>.from(state.items);
    final idx = updated.indexWhere((i) => i.itemId == itemId);
    if (idx < 0) return;
    final newQty = updated[idx].qty + delta;
    if (newQty <= 0) {
      updated.removeAt(idx);
    } else {
      updated[idx] = updated[idx].copyWith(qty: newQty);
    }
    state = state.copyWith(items: updated);
  }

  void setDiscount(String itemId, double pct) {
    final updated = List<CartItem>.from(state.items);
    final idx = updated.indexWhere((i) => i.itemId == itemId);
    if (idx < 0) return;
    updated[idx] =
        updated[idx].copyWith(discountPct: pct.clamp(0.0, 100.0));
    state = state.copyWith(items: updated);
  }

  void setRate(String itemId, double rate) {
    if (rate <= 0) return;
    final updated = List<CartItem>.from(state.items);
    final idx = updated.indexWhere((i) => i.itemId == itemId);
    if (idx < 0) return;
    updated[idx] = updated[idx].copyWith(rate: rate);
    state = state.copyWith(items: updated);
  }

  void removeItem(String itemId) => state = state.copyWith(
        items: state.items.where((i) => i.itemId != itemId).toList(),
      );

  void setPaymentMode(String mode) =>
      state = state.copyWith(paymentMode: mode);

  void setCustomerMobile(String v) =>
      state = state.copyWith(customerMobile: v.isEmpty ? null : v);

  void setCustomerName(String v) =>
      state = state.copyWith(customerName: v.isEmpty ? null : v);

  void clearCart() => state = const CartState();

  // ─── Save bill ──────────────────────────────────────────────────────────────

  Future<void> saveBill(AuthState auth) async {
    if (state.isEmpty || state.isSaving) return;

    final branch = auth.defaultBranch;
    final tenantId = auth.user?.tenancyId ?? '';

    if (tenantId.isEmpty) {
      state = state.copyWith(
        saveStatus: SaveStatus.error,
        saveError: 'Not logged in. Please log in again.',
      );
      return;
    }

    state = state.copyWith(
      saveStatus: SaveStatus.saving,
      clearSaveError: true,
    );

    try {
      final request = SaveBillRequest(
        branchCode: branch?.branchCode ?? '',
        voucherPrefix: branch?.branchInvoicePrefix ?? 'INV',
        salesDetails: state.items,
        paymentMode: state.paymentMode,
        totalAmount: state.grandTotal,
        taxAmount: state.totalTax,
        discountAmount: state.totalDiscount,
        customerMobile: state.customerMobile,
        customerName: state.customerName,
        salesManName: auth.user?.username,
      );

      final voucherNumber = await _salesRepo.saveBill(
        tenantId: tenantId,
        request: request,
      );

      final saved = SavedBillResult(
        voucherNumber: voucherNumber,
        voucherDate: DateTime.now().toIso8601String(),
        branchName: branch?.branchName ?? '',
        branchCode: branch?.branchCode ?? '',
        items: List.unmodifiable(state.items),
        grandTotal: state.grandTotal,
        totalTax: state.totalTax,
        totalDiscount: state.totalDiscount,
        paymentMode: state.paymentMode,
        customerName: state.customerName,
        customerMobile: state.customerMobile,
        salesManName: auth.user?.username,
      );

      state = state.copyWith(
        saveStatus: SaveStatus.saved,
        savedBill: saved,
      );
    } on AppError catch (e) {
      state = state.copyWith(
        saveStatus: SaveStatus.error,
        saveError: e.message,
      );
    } catch (_) {
      state = state.copyWith(
        saveStatus: SaveStatus.error,
        saveError: 'Failed to save bill. Please try again.',
      );
    }
  }

  void resetSaveStatus() => state = state.copyWith(
        saveStatus: SaveStatus.idle,
        clearSavedBill: true,
        clearSaveError: true,
      );
}
