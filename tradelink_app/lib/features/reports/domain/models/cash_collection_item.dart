class CashCollectionItem {
  const CashCollectionItem({
    required this.voucherDate,
    required this.voucherNumber,
    required this.customerName,
    required this.totalAmount,
  });

  final String voucherDate;
  final String voucherNumber;
  final String customerName;
  final double totalAmount;

  factory CashCollectionItem.fromJson(Map<String, dynamic> json) {
    double d(String key) => (json[key] as num?)?.toDouble() ?? 0.0;
    String s(String key) => (json[key] as String?) ?? '';
    return CashCollectionItem(
      voucherDate: s('voucherDate').isNotEmpty ? s('voucherDate') : s('date'),
      voucherNumber: s('voucherNumber').isNotEmpty ? s('voucherNumber') : s('billNumber'),
      customerName: s('customerName').isNotEmpty ? s('customerName') : s('customerMobile'),
      totalAmount: d('totalAmount') != 0 ? d('totalAmount') : d('grandTotal'),
    );
  }
}
