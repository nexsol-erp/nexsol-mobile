import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../features/pos/domain/models/item_with_stock.dart';
import '../../../../features/pos/presentation/providers/item_search_provider.dart';
import '../../domain/models/physical_stock_line.dart';
import '../providers/physical_stock_provider.dart';

class PhysicalStockScreen extends ConsumerStatefulWidget {
  const PhysicalStockScreen({super.key});

  @override
  ConsumerState<PhysicalStockScreen> createState() => _PhysicalStockScreenState();
}

class _PhysicalStockScreenState extends ConsumerState<PhysicalStockScreen> {
  static final _qty = NumberFormat('#,##0.##');

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(physicalStockProvider);
    final auth = ref.watch(authNotifierProvider);
    final branch = auth.defaultBranch;
    final colorScheme = Theme.of(context).colorScheme;

    // React to submit success/error
    ref.listen<PhysicalStockState>(physicalStockProvider, (_, next) {
      if (next.status == PhysicalStockStatus.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Stock correction submitted for ${next.lines.length} item(s).'),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
        ref.read(physicalStockProvider.notifier).reset();
      } else if (next.status == PhysicalStockStatus.error && next.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error!),
            backgroundColor: colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Physical Stock'),
            if (branch != null)
              Text(
                '${branch.branchCode} – ${branch.branchName}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
          ],
        ),
        actions: [
          if (state.lines.isNotEmpty)
            state.isSubmitting
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : FilledButton(
                    onPressed: () => _confirmSubmit(context),
                    child: const Text('Submit'),
                  ),
          const SizedBox(width: 8),
        ],
      ),
      body: state.isEmpty
          ? _EmptyState(onAdd: () => _showItemSearch(context))
          : Column(
              children: [
                _SummaryBar(lines: state.lines),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    itemCount: state.lines.length,
                    itemBuilder: (context, i) => _LineTile(
                      line: state.lines[i],
                      qtyFmt: _qty,
                      onEditQty: () => _showQtyDialog(context, state.lines[i]),
                      onRemove: () => ref
                          .read(physicalStockProvider.notifier)
                          .removeLine(state.lines[i].itemId),
                    ),
                  ),
                ),
              ],
            ),
      floatingActionButton: state.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showItemSearch(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Item'),
            ),
    );
  }

  Future<void> _confirmSubmit(BuildContext context) async {
    final state = ref.read(physicalStockProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Submit Stock Correction'),
        content: Text(
          'Submit physical count for ${state.lines.length} item(s)?\n\n'
          'This will update the system stock to match your physical counts.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(physicalStockProvider.notifier).submit();
    }
  }

  Future<void> _showQtyDialog(BuildContext context, PhysicalStockLine line) async {
    final controller =
        TextEditingController(text: line.physicalQty.toStringAsFixed(2));
    final result = await showDialog<double>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(line.itemName, maxLines: 2, overflow: TextOverflow.ellipsis),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'System qty: ${line.systemQty % 1 == 0 ? line.systemQty.toInt() : line.systemQty.toStringAsFixed(2)} ${line.unitName}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
              ],
              decoration: InputDecoration(
                labelText: 'Physical Qty',
                suffix: Text(line.unitName),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) {
                final v = double.tryParse(controller.text);
                Navigator.pop(context, v);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(controller.text);
              Navigator.pop(context, v);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (result != null && result >= 0) {
      ref
          .read(physicalStockProvider.notifier)
          .updatePhysicalQty(line.itemId, result);
    }
    controller.dispose();
  }

  void _showItemSearch(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _ItemSearchSheet(
        onItemSelected: (item) {
          Navigator.pop(context);
          ref.read(physicalStockProvider.notifier).addItem(
                itemId: item.id,
                itemName: item.itemName,
                unitName: item.unitName,
                systemQty: item.stockQty,
              );
        },
      ),
    );
  }
}

// ─── Summary bar ──────────────────────────────────────────────────────────────

class _SummaryBar extends StatelessWidget {
  const _SummaryBar({required this.lines});

  final List<PhysicalStockLine> lines;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final surplusCount = lines.where((l) => l.differenceQty > 0).length;
    final deficitCount = lines.where((l) => l.differenceQty < 0).length;
    final matchCount = lines.where((l) => l.differenceQty == 0).length;

    return Container(
      color: colorScheme.surfaceContainerLow,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          _SummaryChip(
              label: 'Items', value: '${lines.length}', color: colorScheme.primary),
          const SizedBox(width: 16),
          _SummaryChip(label: 'Surplus', value: '$surplusCount', color: Colors.green),
          const SizedBox(width: 16),
          _SummaryChip(label: 'Deficit', value: '$deficitCount', color: colorScheme.error),
          const SizedBox(width: 16),
          _SummaryChip(
              label: 'Match', value: '$matchCount', color: colorScheme.onSurfaceVariant),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        Text(value,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(fontWeight: FontWeight.w700, color: color)),
      ],
    );
  }
}

// ─── Line tile ────────────────────────────────────────────────────────────────

class _LineTile extends StatelessWidget {
  const _LineTile({
    required this.line,
    required this.qtyFmt,
    required this.onEditQty,
    required this.onRemove,
  });

  final PhysicalStockLine line;
  final NumberFormat qtyFmt;
  final VoidCallback onEditQty;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final diff = line.differenceQty;
    final diffColor = diff > 0
        ? Colors.green.shade700
        : diff < 0
            ? colorScheme.error
            : colorScheme.onSurfaceVariant;
    final diffPrefix = diff > 0 ? '+' : '';

    return ListTile(
      onTap: onEditQty,
      title: Text(line.itemName,
          style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Row(
        children: [
          Text(
            'System: ${_fmtQty(line.systemQty)} ${line.unitName}',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: diffColor.withAlpha(20),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '$diffPrefix${_fmtQty(diff)}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: diffColor,
              ),
            ),
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _fmtQty(line.physicalQty),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              Text(
                line.unitName,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(Icons.delete_outline_rounded, color: colorScheme.error, size: 20),
            onPressed: onRemove,
            tooltip: 'Remove',
          ),
        ],
      ),
    );
  }

  String _fmtQty(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(2);
}

// ─── Empty state ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inventory_2_outlined,
                size: 64, color: colorScheme.outlineVariant),
            const SizedBox(height: 16),
            Text('No items added',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Search for items to start counting physical stock.',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.search_rounded),
              label: const Text('Search Items'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Item search bottom sheet ─────────────────────────────────────────────────

class _ItemSearchSheet extends ConsumerStatefulWidget {
  const _ItemSearchSheet({required this.onItemSelected});

  final ValueChanged<ItemWithStock> onItemSelected;

  @override
  ConsumerState<_ItemSearchSheet> createState() => _ItemSearchSheetState();
}

class _ItemSearchSheetState extends ConsumerState<_ItemSearchSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(itemSearchProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollController) => Column(
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search item by name or barcode…',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _controller.clear();
                          ref.read(itemSearchProvider.notifier).clear();
                          setState(() {});
                        },
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
              onChanged: (q) {
                ref.read(itemSearchProvider.notifier).search(q);
                setState(() {});
              },
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: searchState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Text('Search failed: $e',
                    style: TextStyle(color: colorScheme.error)),
              ),
              data: (items) {
                if (items.isEmpty && _controller.text.length >= 2) {
                  return Center(
                    child: Text('No items found',
                        style: TextStyle(color: colorScheme.onSurfaceVariant)),
                  );
                }
                if (items.isEmpty) {
                  return Center(
                    child: Text('Type at least 2 characters to search',
                        style: TextStyle(color: colorScheme.onSurfaceVariant)),
                  );
                }
                return ListView.builder(
                  controller: scrollController,
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final item = items[i];
                    return ListTile(
                      title: Text(item.itemName,
                          style: const TextStyle(fontWeight: FontWeight.w500)),
                      subtitle: Text(
                        'Stock: ${_fmtQty(item.stockQty)} ${item.unitName}',
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                      trailing: item.stockQty <= 0
                          ? Text('Out of stock',
                              style: TextStyle(
                                  fontSize: 11, color: colorScheme.error))
                          : null,
                      onTap: () => widget.onItemSelected(item),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _fmtQty(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(2);
}
