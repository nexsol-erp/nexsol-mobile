/// A single line item in the POS cart.
class CartItem {
  const CartItem({
    required this.itemId,
    required this.itemName,
    required this.unitName,
    required this.rate,
    required this.taxRate,
    required this.qty,
    this.discountPct = 0.0,
    this.stockQty = 0.0,
    this.barcode,
    this.hsnCode,
  });

  final String itemId;
  final String itemName;
  final String unitName;
  final double rate;
  final double taxRate;
  final double qty;
  final double discountPct;
  final double stockQty;
  final String? barcode;
  final String? hsnCode;

  // ─── Computed totals ───────────────────────────────────────────────────────

  double get grossAmount => rate * qty;
  double get discountAmount => grossAmount * discountPct / 100;
  double get taxableAmount => grossAmount - discountAmount;
  double get taxAmount => taxableAmount * taxRate / 100;
  double get netAmount => taxableAmount + taxAmount;

  CartItem copyWith({
    double? qty,
    double? discountPct,
    double? rate,
  }) =>
      CartItem(
        itemId: itemId,
        itemName: itemName,
        unitName: unitName,
        rate: rate ?? this.rate,
        taxRate: taxRate,
        qty: qty ?? this.qty,
        discountPct: discountPct ?? this.discountPct,
        stockQty: stockQty,
        barcode: barcode,
        hsnCode: hsnCode,
      );

  Map<String, dynamic> toApiJson() => {
        'itemId': itemId,
        'itemName': itemName,
        'barcode': barcode ?? '',
        'qty': qty,
        'rate': rate,
        'standardPrice': rate,
        'taxRate': taxRate,
        'amount': netAmount,
        'unit': unitName,
        'batch': '',
        'expiry': null,
        'description': '',
        'itemCode': '',
      };
}
