class PhysicalStockLine {
  PhysicalStockLine({
    required this.itemId,
    required this.itemName,
    required this.unitName,
    required this.systemQty,
    this.batchNo = '',
    this.physicalQty = 0.0,
  });

  final String itemId;
  final String itemName;
  final String unitName;
  final double systemQty;
  final String batchNo;
  double physicalQty;

  double get differenceQty => physicalQty - systemQty;

  PhysicalStockLine copyWith({double? physicalQty}) => PhysicalStockLine(
        itemId: itemId,
        itemName: itemName,
        unitName: unitName,
        systemQty: systemQty,
        batchNo: batchNo,
        physicalQty: physicalQty ?? this.physicalQty,
      );
}
