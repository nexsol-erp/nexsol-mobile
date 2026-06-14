class ReceiptMode {
  const ReceiptMode({required this.code, required this.label});

  final String code;
  final String label;

  factory ReceiptMode.fromJson(Map<String, dynamic> json) {
    final code = (json['code'] ?? json['mode'] ?? json['name'] ?? '').toString().toUpperCase();
    final label = (json['label'] ?? json['displayName'] ?? json['name'] ?? code).toString();
    return ReceiptMode(code: code, label: label);
  }

  Map<String, dynamic> toJson() => {'code': code, 'label': label};

  static const defaults = [
    ReceiptMode(code: 'CASH', label: 'Cash'),
    ReceiptMode(code: 'CARD', label: 'Card'),
    ReceiptMode(code: 'UPI', label: 'UPI'),
    ReceiptMode(code: 'CREDIT', label: 'Credit'),
  ];
}
