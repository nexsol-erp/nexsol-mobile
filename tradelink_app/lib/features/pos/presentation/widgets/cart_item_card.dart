import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../config/constants.dart';
import '../../../../shared/widgets/permission_guard.dart';
import '../../domain/models/cart_item.dart';
import '../providers/cart_provider.dart';

class CartItemCard extends ConsumerWidget {
  const CartItemCard({super.key, required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(cartProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Item name + remove ──────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.itemName,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  color: colorScheme.error,
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Remove',
                  onPressed: () => notifier.removeItem(item.itemId),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // ── Qty + rate + net ────────────────────────────────────
            Row(
              children: [
                // Quantity controls
                _QtyControl(item: item, notifier: notifier),

                const SizedBox(width: 12),

                // Rate (editable with CHANGE_PRICE permission)
                PermissionGuard(
                  permission: Permissions.changePrice,
                  fallback: _ReadOnlyField(
                    label: 'Rate',
                    value: '₹${item.rate.toStringAsFixed(2)}',
                  ),
                  child: _EditableField(
                    label: 'Rate',
                    value: item.rate.toStringAsFixed(2),
                    onSave: (v) {
                      final parsed = double.tryParse(v);
                      if (parsed != null) notifier.setRate(item.itemId, parsed);
                    },
                  ),
                ),

                const Spacer(),

                // Net amount
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${item.netAmount.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colorScheme.primary,
                          ),
                    ),
                    Text(
                      'incl. tax',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 6),

            // ── Tax + discount info ─────────────────────────────────
            Row(
              children: [
                _InfoChip(
                  label: 'Tax ${item.taxRate.toStringAsFixed(0)}%',
                  value: '₹${item.taxAmount.toStringAsFixed(2)}',
                ),
                const SizedBox(width: 8),

                // Discount (editable with ROLE_DISCOUNT permission)
                PermissionGuard(
                  permission: Permissions.applyDiscount,
                  fallback: item.discountPct > 0
                      ? _InfoChip(
                          label: 'Disc',
                          value: '${item.discountPct.toStringAsFixed(1)}%',
                        )
                      : const SizedBox.shrink(),
                  child: GestureDetector(
                    onTap: () => _showDiscountDialog(context, ref),
                    child: _InfoChip(
                      label: 'Disc',
                      value: item.discountPct > 0
                          ? '${item.discountPct.toStringAsFixed(1)}%'
                          : 'Add',
                      isAction: item.discountPct == 0,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDiscountDialog(
      BuildContext context, WidgetRef ref) async {
    final ctrl =
        TextEditingController(text: item.discountPct.toStringAsFixed(1));
    final result = await showDialog<double>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Set Discount %'),
        content: TextField(
          controller: ctrl,
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Discount %',
            suffixText: '%',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text);
              Navigator.pop(context, v);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (result != null) {
      ref.read(cartProvider.notifier).setDiscount(item.itemId, result);
    }
  }
}

// ─── Helper widgets ───────────────────────────────────────────────────────────

class _QtyControl extends StatelessWidget {
  const _QtyControl({required this.item, required this.notifier});

  final CartItem item;
  final CartNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colorScheme.outline),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _QtyBtn(
            icon: Icons.remove,
            onTap: () => notifier.decrementQty(item.itemId),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              item.qty % 1 == 0
                  ? item.qty.toInt().toString()
                  : item.qty.toStringAsFixed(2),
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          _QtyBtn(
            icon: Icons.add,
            onTap: () => notifier.incrementQty(item.itemId),
          ),
        ],
      ),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  const _QtyBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 18),
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                )),
        Text(value,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _EditableField extends StatelessWidget {
  const _EditableField(
      {required this.label,
      required this.value,
      required this.onSave});

  final String label;
  final String value;
  final void Function(String) onSave;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showEditor(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  )),
          Row(
            children: [
              Text('₹$value',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(fontWeight: FontWeight.w500)),
              const SizedBox(width: 2),
              Icon(Icons.edit_rounded,
                  size: 12,
                  color: Theme.of(context).colorScheme.primary),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showEditor(BuildContext context) async {
    final ctrl = TextEditingController(text: value);
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Edit $label'),
        content: TextField(
          controller: ctrl,
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: InputDecoration(labelText: label, prefixText: '₹'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, ctrl.text),
              child: const Text('Save')),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) onSave(result);
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip(
      {required this.label, required this.value, this.isAction = false});

  final String label;
  final String value;
  final bool isAction;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isAction
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '$label: $value',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isAction
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}
