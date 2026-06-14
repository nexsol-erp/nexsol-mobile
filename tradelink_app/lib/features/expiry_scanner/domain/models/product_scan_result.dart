class ProductScanResult {
  const ProductScanResult({
    this.barcode,
    this.itemName,
    this.batchCode,
    this.expiryDate,
    this.mfgDate,
    this.manufacturer,
    this.mrp,
    this.additionalInfo,
  });

  final String? barcode;
  final String? itemName;
  final String? batchCode;
  final String? expiryDate;
  final String? mfgDate;
  final String? manufacturer;
  final double? mrp;
  final String? additionalInfo;

  factory ProductScanResult.fromJson(Map<String, dynamic> json) =>
      ProductScanResult(
        barcode:        json['barcode'] as String?,
        itemName:       json['itemName'] as String?,
        batchCode:      json['batchCode'] as String?,
        expiryDate:     json['expiryDate'] as String?,
        mfgDate:        json['mfgDate'] as String?,
        manufacturer:   json['manufacturer'] as String?,
        mrp:            (json['mrp'] as num?)?.toDouble(),
        additionalInfo: json['additionalInfo'] as String?,
      );

  bool get hasExpiry => expiryDate != null && expiryDate!.isNotEmpty;

  ExpiryStatus get expiryStatus {
    if (!hasExpiry) return ExpiryStatus.unknown;
    final parsed = DateTime.tryParse(expiryDate!);
    if (parsed == null) return ExpiryStatus.unknown;
    final now = DateTime.now();
    if (parsed.isBefore(now)) return ExpiryStatus.expired;
    if (parsed.isBefore(now.add(const Duration(days: 90)))) {
      return ExpiryStatus.expiringSoon;
    }
    return ExpiryStatus.good;
  }
}

enum ExpiryStatus { good, expiringSoon, expired, unknown }
