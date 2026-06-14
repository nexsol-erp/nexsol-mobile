class Branch {
  const Branch({
    required this.id,
    required this.branchName,
    required this.branchCode,
    required this.branchState,
    required this.branchGst,
    required this.branchInvoicePrefix,
    required this.isControlBranch,
    required this.branchType,
  });

  final String id;
  final String branchName;
  final String branchCode;
  final String branchState;
  final String branchGst;
  final String branchInvoicePrefix;
  final bool isControlBranch;
  final String branchType;

  factory Branch.fromJson(Map<String, dynamic> json) {
    return Branch(
      id: json['id'] as String? ?? '',
      branchName: json['branchName'] as String? ?? '',
      branchCode: json['branchCode'] as String? ?? '',
      branchState: json['branchState'] as String? ?? '',
      branchGst: json['branchGst'] as String? ?? '',
      branchInvoicePrefix: json['branchInvoicePrefix'] as String? ?? '',
      isControlBranch: (json['isControlBranch'] as String?) == 'Y',
      branchType: json['branchType'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'branchName': branchName,
        'branchCode': branchCode,
        'branchState': branchState,
        'branchGst': branchGst,
        'branchInvoicePrefix': branchInvoicePrefix,
        'isControlBranch': isControlBranch ? 'Y' : 'N',
        'branchType': branchType,
      };
}
