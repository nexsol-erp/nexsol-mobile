class HsnPurchaseItem {
  const HsnPurchaseItem({
    required this.itemName,
    required this.hsnCode,
    required this.unitName,
    required this.quantity,
    required this.taxRate,
    required this.purchaseRate,
    required this.amount,
    required this.branchCode,
  });

  final String itemName;
  final String hsnCode;
  final String unitName;
  final double quantity;
  final double taxRate;
  final double purchaseRate;
  final double amount;
  final String branchCode;

  factory HsnPurchaseItem.fromJson(Map<String, dynamic> json) {
    double d(String key) => (json[key] as num?)?.toDouble() ?? 0.0;
    String s(String key) => (json[key] as String?) ?? '';
    return HsnPurchaseItem(
      itemName: s('itemName'),
      hsnCode: s('hsnCode'),
      unitName: s('unitName'),
      quantity: d('quantity'),
      taxRate: d('taxRate'),
      purchaseRate: d('purchaseRate'),
      amount: d('amount'),
      branchCode: s('branchCode'),
    );
  }
}
