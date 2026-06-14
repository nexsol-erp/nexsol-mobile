import 'package:intl/intl.dart';

class ReportFilter {
  const ReportFilter({
    required this.from,
    required this.to,
    this.branchCode,
    this.search,
    this.page = 0,
    this.size = 20,
  });

  final DateTime from;
  final DateTime to;
  final String? branchCode;
  final String? search;
  final int page;
  final int size;

  static final _apiFormat = DateFormat('yyyy-MM-dd');
  static final _isoFormat = DateFormat("yyyy-MM-dd'T'HH:mm:ss");
  static final _displayFormat = DateFormat('dd MMM yyyy');

  String get fromStr => _apiFormat.format(from);
  String get toStr => _apiFormat.format(to);
  String get fromDisplay => _displayFormat.format(from);
  String get toDisplay => _displayFormat.format(to);

  Map<String, dynamic> toQueryParams() => {
        'from': fromStr,
        'to': toStr,
        if (branchCode != null && branchCode!.isNotEmpty) 'branchCode': branchCode,
        if (search != null && search!.isNotEmpty) 'search': search,
        'page': page,
        'size': size,
      };

  Map<String, dynamic> toItemSalesQueryParams() => {
        'startDate': _isoFormat.format(from),
        'endDate': _isoFormat.format(DateTime(to.year, to.month, to.day, 23, 59, 59)),
        if (branchCode != null && branchCode!.isNotEmpty) 'branchCode': branchCode,
        if (search != null && search!.isNotEmpty) 'search': search,
        'page': page,
        'size': size,
      };

  Map<String, dynamic> toBranchStockQueryParams() => {
        if (branchCode != null && branchCode!.isNotEmpty) 'branchCode': branchCode,
        if (search != null && search!.isNotEmpty) 'search': search,
        'page': page,
        'size': size,
      };

  Map<String, dynamic> toSalesSummaryQueryParams() => {
        if (branchCode != null && branchCode!.isNotEmpty) 'branchCode': branchCode,
        if (search != null && search!.isNotEmpty) 'voucherNumber': search,
        'page': page,
        'size': size,
      };

  Map<String, dynamic> toHsnQueryParams() => {
        'fromDate': _isoFormat.format(from),
        'toDate': _isoFormat.format(DateTime(to.year, to.month, to.day, 23, 59, 59)),
        if (branchCode != null && branchCode!.isNotEmpty) 'branchCode': branchCode,
      };

  Map<String, dynamic> toStockQueryParams() => toBranchStockQueryParams();

  ReportFilter copyWith({
    DateTime? from,
    DateTime? to,
    String? branchCode,
    String? search,
    int? page,
    int? size,
  }) =>
      ReportFilter(
        from: from ?? this.from,
        to: to ?? this.to,
        branchCode: branchCode ?? this.branchCode,
        search: search ?? this.search,
        page: page ?? this.page,
        size: size ?? this.size,
      );

  ReportFilter withBranch(String? code) => copyWith(branchCode: code ?? '', page: 0);
  ReportFilter withSearch(String? q) => copyWith(search: q ?? '', page: 0);
  ReportFilter withDateRange(DateTime f, DateTime t) => copyWith(from: f, to: t, page: 0);
  ReportFilter resetPage() => copyWith(page: 0);
  ReportFilter nextPage() => copyWith(page: page + 1);

  static ReportFilter today() {
    final n = DateTime.now();
    return ReportFilter(from: DateTime(n.year, n.month, n.day), to: DateTime(n.year, n.month, n.day));
  }

  static ReportFilter thisWeek() {
    final n = DateTime.now();
    final mon = n.subtract(Duration(days: n.weekday - 1));
    return ReportFilter(from: DateTime(mon.year, mon.month, mon.day), to: DateTime(n.year, n.month, n.day));
  }

  static ReportFilter thisMonth() {
    final n = DateTime.now();
    return ReportFilter(from: DateTime(n.year, n.month, 1), to: DateTime(n.year, n.month, n.day));
  }
}
