import 'package:intl/intl.dart';
import 'cart_item.dart';

/// Request body for POST /api/{tenantId}/sales
class SaveBillRequest {
  const SaveBillRequest({
    required this.branchCode,
    required this.voucherPrefix,
    required this.salesDetails,
    required this.paymentMode,
    required this.totalAmount,
    required this.taxAmount,
    required this.discountAmount,
    this.customerMobile,
    this.customerName,
    this.salesManName,
  });

  final String branchCode;
  final String voucherPrefix;
  final List<CartItem> salesDetails;
  final String paymentMode;
  final double totalAmount;
  final double taxAmount;
  final double discountAmount;
  final String? customerMobile;
  final String? customerName;
  final String? salesManName;

  Map<String, dynamic> toJson() {
    final now = DateTime.now();
    final dateStr = DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(now);
    final voucherNumber = '$voucherPrefix-${now.millisecondsSinceEpoch}';

    return {
      if (customerMobile != null && customerMobile!.isNotEmpty)
        'customerMobile': customerMobile,
      if (salesManName != null && salesManName!.isNotEmpty)
        'salesManName': salesManName,
      'voucherDate': dateStr,
      'voucherPrefix': voucherPrefix,
      'voucherNumber': voucherNumber,
      'branch_code': branchCode,
      'salesDetails': salesDetails.map((i) => i.toApiJson()).toList(),
    };
  }
}

/// Holds the saved bill details returned by the backend.
class SavedBillResult {
  const SavedBillResult({
    required this.voucherNumber,
    required this.voucherDate,
    required this.branchName,
    required this.branchCode,
    required this.items,
    required this.grandTotal,
    required this.totalTax,
    required this.totalDiscount,
    required this.paymentMode,
    this.customerName,
    this.customerMobile,
    this.salesManName,
  });

  final String voucherNumber;
  final String voucherDate;
  final String branchName;
  final String branchCode;
  final List<CartItem> items;
  final double grandTotal;
  final double totalTax;
  final double totalDiscount;
  final String paymentMode;
  final String? customerName;
  final String? customerMobile;
  final String? salesManName;
}
