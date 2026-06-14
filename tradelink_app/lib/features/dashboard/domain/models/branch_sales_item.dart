class BranchSalesItem {
  const BranchSalesItem({required this.branchCode, required this.totalSales});

  final String branchCode;
  final double totalSales;

  factory BranchSalesItem.fromJson(Map<String, dynamic> json) {
    return BranchSalesItem(
      branchCode: (json['branchCode'] as String?) ?? '',
      totalSales: (json['totalSales'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
