import 'cart_item.dart';

/// Item returned by GET /api/{tenancyId}/items-search-with-stock
class ItemWithStock {
  const ItemWithStock({
    required this.id,
    required this.itemName,
    required this.unitName,
    required this.standardPrice,
    required this.taxRate,
    this.stockQty = 0.0,
    this.barcode,
    this.itemCode,
    this.hsnCode,
    this.cessRate = 0.0,
  });

  final String id;
  final String itemName;
  final String unitName;
  final double standardPrice;
  final double taxRate;
  final double stockQty;
  final String? barcode;
  final String? itemCode;
  final String? hsnCode;
  final double cessRate;

  factory ItemWithStock.fromJson(Map<String, dynamic> json) {
    return ItemWithStock(
      id: json['id'] as String? ?? '',
      itemName: json['itemName'] as String? ?? '',
      unitName: json['unitName'] as String? ?? '',
      standardPrice: (json['standardPrice'] as num?)?.toDouble() ?? 0.0,
      taxRate: (json['taxRate'] as num?)?.toDouble() ?? 0.0,
      stockQty: (json['stockQty'] as num?)?.toDouble() ?? 0.0,
      barcode: json['barcode'] as String?,
      itemCode: json['itemCode'] as String?,
      hsnCode: json['hsnCode'] as String?,
      cessRate: (json['cessRate'] as num?)?.toDouble() ?? 0.0,
    );
  }

  CartItem toCartItem() => CartItem(
        itemId: id,
        itemName: itemName,
        unitName: unitName,
        rate: standardPrice,
        taxRate: taxRate,
        qty: 1.0,
        stockQty: stockQty,
        barcode: barcode,
        hsnCode: hsnCode,
      );
}
