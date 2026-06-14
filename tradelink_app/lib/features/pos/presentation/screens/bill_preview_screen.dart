import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../router/app_router.dart';
import '../../../../features/settings/presentation/providers/printer_provider.dart';
import '../../../../features/pos/services/print_service.dart';
import '../../domain/models/save_bill_request.dart';
import '../providers/cart_provider.dart';

class BillPreviewScreen extends ConsumerStatefulWidget {
  const BillPreviewScreen({super.key, required this.bill});

  final SavedBillResult bill;

  @override
  ConsumerState<BillPreviewScreen> createState() => _BillPreviewScreenState();
}

class _BillPreviewScreenState extends ConsumerState<BillPreviewScreen> {
  bool _isPrinting = false;

  @override
  void initState() {
    super.initState();
    // Auto-print if enabled in printer settings
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final settings = ref.read(printerProvider);
      if (settings.autoPrint && settings.hasPrinter) {
        _print();
      }
    });
  }

  Future<void> _print() async {
    if (_isPrinting) return;
    setState(() => _isPrinting = true);
    final service = ref.read(printServiceProvider);
    final result = await service.printBill(widget.bill);
    if (mounted) {
      setState(() => _isPrinting = false);
      if (!result.isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.error ?? 'Print failed'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final currFmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
    final dateFmt = DateFormat('dd MMM yyyy, hh:mm a');
    final bill = widget.bill;

    DateTime? parsedDate;
    try {
      parsedDate = DateTime.parse(bill.voucherDate);
    } catch (_) {
      parsedDate = DateTime.now();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bill Preview'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.add_shopping_cart_rounded),
            label: const Text('New Bill'),
            onPressed: () {
              ref.read(cartProvider.notifier).clearCart();
              context.go(AppRoutes.pos);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Success banner ──────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                border: Border.all(color: Colors.green.shade300),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded,
                      color: Colors.green, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bill Saved Successfully',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                color: Colors.green.shade800,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Text(
                          bill.voucherNumber,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: Colors.green.shade900,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Bill header ─────────────────────────────────────────
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.branchName.isNotEmpty
                          ? bill.branchName
                          : 'TradeLink ERP',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (bill.branchCode.isNotEmpty)
                      Text(
                        'Branch: ${bill.branchCode}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    const Divider(height: 16),
                    _InfoRow('Date', dateFmt.format(parsedDate)),
                    _InfoRow('Voucher', bill.voucherNumber),
                    _InfoRow('Payment', bill.paymentMode),
                    if (bill.salesManName != null)
                      _InfoRow('Cashier', bill.salesManName!),
                    if (bill.customerMobile != null)
                      _InfoRow('Customer', bill.customerMobile!),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ── Items ────────────────────────────────────────────────
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Items',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    const Divider(height: 1),
                    ...bill.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    item.itemName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                            fontWeight: FontWeight.w500),
                                  ),
                                ),
                                Text(
                                  currFmt.format(item.netAmount),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                          fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                            Text(
                              '${_qtyStr(item.qty)} × ${currFmt.format(item.rate)}'
                              '${item.discountPct > 0 ? ' · Disc ${item.discountPct.toStringAsFixed(1)}%' : ''}'
                              ' · Tax ${item.taxRate.toStringAsFixed(0)}%',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ── Totals ───────────────────────────────────────────────
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _TotalRow('Subtotal',
                        currFmt.format(bill.grandTotal - bill.totalTax)),
                    if (bill.totalDiscount > 0)
                      _TotalRow(
                        'Discount',
                        '- ${currFmt.format(bill.totalDiscount)}',
                        color: Colors.green,
                      ),
                    _TotalRow('Tax', currFmt.format(bill.totalTax)),
                    const Divider(height: 16),
                    _TotalRow(
                      'Grand Total',
                      currFmt.format(bill.grandTotal),
                      isBold: true,
                      color: colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ── Actions ──────────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: _isPrinting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.print_rounded),
                    label: Text(_isPrinting ? 'Printing…' : 'Print'),
                    onPressed: _isPrinting ? null : _print,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.add_shopping_cart_rounded),
                    label: const Text('New Bill'),
                    onPressed: () {
                      ref.read(cartProvider.notifier).clearCart();
                      context.go(AppRoutes.pos);
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  String _qtyStr(double qty) =>
      qty % 1 == 0 ? qty.toInt().toString() : qty.toStringAsFixed(2);
}

// ─── Helper widgets ───────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow(this.label, this.value,
      {this.isBold = false, this.color});
  final String label;
  final String value;
  final bool isBold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = (isBold
            ? Theme.of(context).textTheme.titleMedium
            : Theme.of(context).textTheme.bodyMedium)
        ?.copyWith(
      fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
      color: color,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}
