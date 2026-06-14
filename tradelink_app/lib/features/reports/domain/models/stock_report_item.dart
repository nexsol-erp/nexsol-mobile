class StockReportItem {
  const StockReportItem({
    required this.itemId,
    required this.itemName,
    required this.totalQty,
  });

  final String itemId;
  final String itemName;
  final double totalQty;

  factory StockReportItem.fromJson(Map<String, dynamic> json) {
    double d(String key) => (json[key] as num?)?.toDouble() ?? 0.0;
    String s(String key) => (json[key] as String?) ?? '';
    return StockReportItem(
      itemId: s('itemId'),
      itemName: s('itemName'),
      totalQty: d('totalQty'),
    );
  }
}
