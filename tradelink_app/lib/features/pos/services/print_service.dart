import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import '../../../features/settings/domain/models/printer_settings.dart';
import '../../../features/settings/presentation/providers/printer_provider.dart';
import '../domain/models/save_bill_request.dart';

final printServiceProvider = Provider<PrintService>((ref) {
  return PrintService(ref.watch(printerProvider));
});

class PrintResult {
  const PrintResult.success() : error = null;
  const PrintResult.failure(this.error);

  final String? error;
  bool get isSuccess => error == null;
}

class PrintService {
  PrintService(this._settings);

  final PrinterSettings _settings;

  Future<PrintResult> printBill(SavedBillResult bill) async {
    if (!_settings.hasPrinter) {
      return const PrintResult.failure(
          'No printer selected. Go to Printer Settings first.');
    }
    return _doPrint(_buildReceiptBytes(bill, _settings));
  }

  Future<PrintResult> printTest() async {
    if (!_settings.hasPrinter) {
      return const PrintResult.failure('No printer selected.');
    }
    final w = _settings.paperSize.charsPerLine;
    final text = [
      '=' * w,
      _center('TEST PRINT', w),
      '=' * w,
      _center('TradeLink ERP', w),
      _center('Printer connected!', w),
      '=' * w,
      '',
      '',
      '',
    ].join('\n');
    return _doPrint(_textToBytes(text));
  }

  Future<PrintResult> _doPrint(List<int> bytes) async {
    try {
      final connected = await PrintBluetoothThermal.connect(
          macPrinterAddress: _settings.deviceAddress!);
      if (!connected) {
        return const PrintResult.failure(
            'Could not connect to printer. Ensure it is on and paired.');
      }
      await Future.delayed(const Duration(milliseconds: 600));

      final ok = await PrintBluetoothThermal.writeBytes(bytes);
      await PrintBluetoothThermal.disconnect;

      return ok
          ? const PrintResult.success()
          : const PrintResult.failure('Print command failed.');
    } on Exception catch (e) {
      try {
        await PrintBluetoothThermal.disconnect;
      } catch (_) {}
      return PrintResult.failure(e.toString());
    }
  }

  // ─── Receipt builder ───────────────────────────────────────────────────────

  List<int> _buildReceiptBytes(
      SavedBillResult bill, PrinterSettings settings) {
    final w = settings.paperSize.charsPerLine;
    final sb = StringBuffer();

    void sep() => sb.writeln('-' * w);
    void doubleSep() => sb.writeln('=' * w);

    // Header
    doubleSep();
    sb.writeln(_center(
        bill.branchName.isNotEmpty ? bill.branchName : 'TradeLink ERP', w));
    if (bill.branchCode.isNotEmpty) {
      sb.writeln(_center('Branch: ${bill.branchCode}', w));
    }
    doubleSep();

    // Bill info
    sb.writeln(_row('Bill No:', bill.voucherNumber, w));
    final dt = DateTime.tryParse(bill.voucherDate) ?? DateTime.now();
    sb.writeln(_row(
      'Date:',
      '${_pad2(dt.day)}/${_pad2(dt.month)}/${dt.year} '
          '${_pad2(dt.hour)}:${_pad2(dt.minute)}',
      w,
    ));
    if (bill.salesManName != null) {
      sb.writeln(_row('Cashier:', bill.salesManName!, w));
    }
    if (bill.customerMobile != null) {
      sb.writeln(_row('Customer:', bill.customerMobile!, w));
    }
    sep();

    // Items header
    const qtyW = 5;
    const amtW = 9;
    final nameW = w - qtyW - amtW - 2;
    sb.writeln(
        '${'Item'.padRight(nameW)} ${'Qty'.padLeft(qtyW)} ${'Amt'.padLeft(amtW)}');
    sep();

    // Items
    for (final item in bill.items) {
      final name = item.itemName.length > nameW
          ? item.itemName.substring(0, nameW)
          : item.itemName.padRight(nameW);
      sb.writeln('$name ${_fmt(item.qty).padLeft(qtyW)} '
          '${_money(item.netAmount).padLeft(amtW)}');
      if (item.discountPct > 0) {
        sb.writeln(
            '  Disc ${item.discountPct.toStringAsFixed(1)}%  -${_money(item.discountAmount)}');
      }
    }
    sep();

    // Totals
    sb.writeln(_row('Subtotal:', _money(bill.grandTotal - bill.totalTax), w));
    if (bill.totalDiscount > 0) {
      sb.writeln(_row('Discount:', '-${_money(bill.totalDiscount)}', w));
    }
    sb.writeln(_row('Tax:', _money(bill.totalTax), w));
    doubleSep();
    sb.writeln(_row('GRAND TOTAL:', _money(bill.grandTotal), w));
    doubleSep();
    sb.writeln(_row('Payment:', bill.paymentMode, w));
    sep();

    // Footer
    sb.writeln(_center('Thank you for your business!', w));
    sb.writeln(_center('Powered by TradeLink ERP', w));
    sb.writeln('\n\n\n');

    return _textToBytes(sb.toString());
  }

  List<int> _textToBytes(String text) {
    // ESC @ = initialize printer
    final init = [0x1B, 0x40];
    // GS V 65 0 = partial cut after 3 line feeds
    final cut = [0x1D, 0x56, 0x41, 0x00];
    return [...init, ...text.codeUnits, ...cut];
  }

  String _center(String s, int w) {
    if (s.length >= w) return s;
    final pad = (w - s.length) ~/ 2;
    return '${' ' * pad}$s';
  }

  String _row(String left, String right, int w) {
    final spaces = w - left.length - right.length;
    return spaces > 0 ? '$left${' ' * spaces}$right' : '$left $right';
  }

  String _pad2(int n) => n.toString().padLeft(2, '0');
  String _money(double v) => v.toStringAsFixed(2);
  String _fmt(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
}
