class SalesReportItem {
  const SalesReportItem({
    required this.itemName,
    required this.totalSales,
    required this.totalPurchase,
    required this.totalProfit,
  });

  final String itemName;
  final double totalSales;
  final double totalPurchase;
  final double totalProfit;

  factory SalesReportItem.fromJson(Map<String, dynamic> json) {
    double d(String key) => (json[key] as num?)?.toDouble() ?? 0.0;
    String s(String key) => (json[key] as String?) ?? '';
    return SalesReportItem(
      itemName: s('itemName'),
      totalSales: d('totalSales'),
      totalPurchase: d('totalPurchase'),
      totalProfit: d('totalProfit'),
    );
  }
}
