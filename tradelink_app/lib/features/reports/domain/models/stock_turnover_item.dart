class StockTurnoverItem {
  const StockTurnoverItem({
    required this.itemName,
    required this.totalPurchasedQty,
    required this.totalSoldQty,
    required this.stockTurnoverRate,
  });

  final String itemName;
  final double totalPurchasedQty;
  final double totalSoldQty;
  final double stockTurnoverRate;

  factory StockTurnoverItem.fromJson(Map<String, dynamic> json) {
    double d(String key) => (json[key] as num?)?.toDouble() ?? 0.0;
    String s(String key) => (json[key] as String?) ?? '';
    return StockTurnoverItem(
      itemName: s('itemName'),
      totalPurchasedQty: d('totalPurchasedQty'),
      totalSoldQty: d('totalSoldQty'),
      stockTurnoverRate: d('stockTurnoverRate'),
    );
  }
}
