class BranchInventoryItem {
  const BranchInventoryItem({
    required this.itemId,
    required this.itemName,
    required this.barcode,
    required this.qtyIn,
    required this.qtyOut,
    required this.voucherDate,
    required this.voucherNumber,
    required this.voucherType,
    required this.batchCode,
    required this.description,
  });

  final String itemId;
  final String itemName;
  final String barcode;
  final double qtyIn;
  final double qtyOut;
  final String voucherDate;
  final String voucherNumber;
  final String voucherType;
  final String batchCode;
  final String description;

  factory BranchInventoryItem.fromJson(Map<String, dynamic> json) =>
      BranchInventoryItem(
        itemId: json['itemId']?.toString() ?? '',
        itemName: json['itemName']?.toString() ?? '',
        barcode: json['barcode']?.toString() ?? '',
        qtyIn: (json['qtyIn'] as num?)?.toDouble() ?? 0.0,
        qtyOut: (json['qtyOut'] as num?)?.toDouble() ?? 0.0,
        voucherDate: json['voucherDate']?.toString() ?? '',
        voucherNumber: json['voucherNumber']?.toString() ?? '',
        voucherType: json['voucherType']?.toString() ?? '',
        batchCode: json['batchCode']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
      );
}

/// Items grouped by itemId for display in the ledger.
class BranchInventoryGroup {
  const BranchInventoryGroup({
    required this.itemId,
    required this.itemName,
    required this.barcode,
    required this.totalQtyIn,
    required this.totalQtyOut,
    required this.transactions,
  });

  final String itemId;
  final String itemName;
  final String barcode;
  final double totalQtyIn;
  final double totalQtyOut;
  double get netQty => totalQtyIn - totalQtyOut;
  final List<BranchInventoryItem> transactions;

  static List<BranchInventoryGroup> groupFrom(List<BranchInventoryItem> items) {
    final map = <String, List<BranchInventoryItem>>{};
    for (final item in items) {
      (map[item.itemId] ??= []).add(item);
    }
    return map.entries.map((e) {
      final txns = e.value;
      return BranchInventoryGroup(
        itemId: e.key,
        itemName: txns.first.itemName,
        barcode: txns.first.barcode,
        totalQtyIn: txns.fold(0.0, (s, t) => s + t.qtyIn),
        totalQtyOut: txns.fold(0.0, (s, t) => s + t.qtyOut),
        transactions: txns,
      );
    }).toList();
  }
}
