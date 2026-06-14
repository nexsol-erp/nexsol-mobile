import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../shared/models/branch.dart';
import '../../domain/models/branch_inventory_item.dart';
import '../providers/report_providers.dart';

class BranchInventoryScreen extends ConsumerStatefulWidget {
  const BranchInventoryScreen({super.key});

  @override
  ConsumerState<BranchInventoryScreen> createState() =>
      _BranchInventoryScreenState();
}

class _BranchInventoryScreenState extends ConsumerState<BranchInventoryScreen> {
  DateTime _date = DateTime.now();
  String? _branchCode;
  final _expandedItems = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    final auth = ref.read(authNotifierProvider);
    if (_branchCode == null && auth.defaultBranch != null) {
      setState(() => _branchCode = auth.defaultBranch!.branchCode);
    }
    final branch = _branchCode ?? auth.defaultBranch?.branchCode ?? '';
    ref.read(branchInventoryProvider.notifier).load(date: _date, branchCode: branch);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _date = picked);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(branchInventoryProvider);
    final auth = ref.watch(authNotifierProvider);
    final branches = auth.branches;

    return Scaffold(
      appBar: AppBar(title: const Text('Branch Inventory Ledger')),
      body: Column(
        children: [
          _FilterBar(
            date: _date,
            branchCode: _branchCode,
            branches: branches,
            onDateTap: _pickDate,
            onBranchChanged: (code) {
              setState(() => _branchCode = code);
              _load();
            },
          ),
          const Divider(height: 1),
          Expanded(child: _Body(state: state, expandedItems: _expandedItems)),
        ],
      ),
    );
  }
}

// ─── Filter bar ────────────────────────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.date,
    required this.branchCode,
    required this.branches,
    required this.onDateTap,
    required this.onBranchChanged,
  });

  final DateTime date;
  final String? branchCode;
  final List<Branch> branches;
  final VoidCallback onDateTap;
  final ValueChanged<String?> onBranchChanged;

  static final _fmt = DateFormat('dd MMM yyyy');

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onDateTap,
              borderRadius: BorderRadius.circular(8),
              child: InputDecorator(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.calendar_today_rounded, size: 18),
                  labelText: 'Date',
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        BorderSide(color: colorScheme.outline.withAlpha(128)),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                child: Text(_fmt.format(date),
                    style: Theme.of(context).textTheme.bodyMedium),
              ),
            ),
          ),
          if (branches.length > 1) ...[
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: branchCode?.isEmpty == true ? null : branchCode,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.store_rounded, size: 18),
                  labelText: 'Branch',
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        BorderSide(color: colorScheme.outline.withAlpha(128)),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                items: branches
                    .map((b) => DropdownMenuItem<String>(
                          value: b.branchCode,
                          child: Text(b.branchCode,
                              overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: onBranchChanged,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Body ──────────────────────────────────────────────────────────────────────

class _Body extends StatelessWidget {
  const _Body({required this.state, required this.expandedItems});

  final BranchInventoryState state;
  final Set<String> expandedItems;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(state.error!,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.error)),
        ),
      );
    }
    if (state.groups.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inventory_2_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.outlineVariant),
            const SizedBox(height: 12),
            Text('No transactions found for this date',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      );
    }

    // Summary totals
    final totalIn =
        state.groups.fold(0.0, (s, g) => s + g.totalQtyIn);
    final totalOut =
        state.groups.fold(0.0, (s, g) => s + g.totalQtyOut);

    return Column(
      children: [
        _SummaryStrip(totalIn: totalIn, totalOut: totalOut),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
            itemCount: state.groups.length,
            itemBuilder: (context, index) {
              final group = state.groups[index];
              return _GroupCard(group: group, expandedItems: expandedItems);
            },
          ),
        ),
      ],
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.totalIn, required this.totalOut});
  final double totalIn;
  final double totalOut;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      color: colorScheme.surfaceContainerHighest.withAlpha(80),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _chip(context, 'Total In', totalIn, Colors.green.shade700),
          const SizedBox(width: 12),
          _chip(context, 'Total Out', totalOut, Colors.red.shade700),
          const SizedBox(width: 12),
          _chip(context, 'Net', totalIn - totalOut,
              (totalIn - totalOut) >= 0
                  ? Colors.blue.shade700
                  : Colors.orange.shade700),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String label, double value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withAlpha(60)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: color)),
            Text(_fmt(value),
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(color: color, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  String _fmt(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(2);
}

// ─── Group card (expandable) ───────────────────────────────────────────────────

class _GroupCard extends StatefulWidget {
  const _GroupCard({required this.group, required this.expandedItems});
  final BranchInventoryGroup group;
  final Set<String> expandedItems;

  @override
  State<_GroupCard> createState() => _GroupCardState();
}

class _GroupCardState extends State<_GroupCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.expandedItems.contains(widget.group.itemId);
  }

  void _toggle() {
    setState(() {
      _expanded = !_expanded;
      if (_expanded) {
        widget.expandedItems.add(widget.group.itemId);
      } else {
        widget.expandedItems.remove(widget.group.itemId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.group;
    final colorScheme = Theme.of(context).colorScheme;
    final netColor = g.netQty >= 0 ? Colors.green.shade700 : Colors.red.shade700;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          InkWell(
            onTap: _toggle,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(g.itemName,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600)),
                        if (g.barcode.isNotEmpty)
                          Text(g.barcode,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _QtyBadge('In', g.totalQtyIn, Colors.green.shade700),
                  const SizedBox(width: 6),
                  _QtyBadge('Out', g.totalQtyOut, Colors.red.shade700),
                  const SizedBox(width: 6),
                  _QtyBadge('Net', g.netQty, netColor),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            Divider(height: 1, color: colorScheme.outlineVariant.withAlpha(80)),
            _TransactionsTable(transactions: g.transactions),
          ],
        ],
      ),
    );
  }
}

class _QtyBadge extends StatelessWidget {
  const _QtyBadge(this.label, this.value, this.color);
  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: color, fontSize: 9)),
        Text(_fmt(value),
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: color, fontWeight: FontWeight.w700)),
      ],
    );
  }

  String _fmt(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
}

// ─── Transactions table ────────────────────────────────────────────────────────

class _TransactionsTable extends StatelessWidget {
  const _TransactionsTable({required this.transactions});
  final List<BranchInventoryItem> transactions;

  static final _dtFmt = DateFormat('dd/MM HH:mm');

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(
        children: [
          // Header
          Row(
            children: [
              Expanded(
                  flex: 3,
                  child: _hdr(context, 'Voucher')),
              Expanded(
                  flex: 2,
                  child: _hdr(context, 'Type')),
              _hdrW(context, 'In', 40),
              _hdrW(context, 'Out', 40),
            ],
          ),
          Divider(height: 8, color: colorScheme.outlineVariant.withAlpha(80)),
          ...transactions.map((t) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.voucherNumber,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis),
                          if (t.voucherDate.isNotEmpty)
                            Text(
                              _safeFormatDate(t.voucherDate),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                      color: colorScheme.onSurfaceVariant),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(t.voucherType,
                          style: Theme.of(context).textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis),
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(
                        t.qtyIn > 0 ? _fmt(t.qtyIn) : '-',
                        textAlign: TextAlign.right,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: t.qtyIn > 0
                                ? Colors.green.shade700
                                : colorScheme.onSurfaceVariant),
                      ),
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(
                        t.qtyOut > 0 ? _fmt(t.qtyOut) : '-',
                        textAlign: TextAlign.right,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: t.qtyOut > 0
                                ? Colors.red.shade700
                                : colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _hdr(BuildContext context, String text) => Text(text,
      style: Theme.of(context)
          .textTheme
          .labelSmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant));

  Widget _hdrW(BuildContext context, String text, double w) => SizedBox(
      width: w,
      child: Text(text,
          textAlign: TextAlign.right,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)));

  String _safeFormatDate(String raw) {
    final dt = DateTime.tryParse(raw);
    return dt != null ? _dtFmt.format(dt) : raw;
  }

  String _fmt(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
}
