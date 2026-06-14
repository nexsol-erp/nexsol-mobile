import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/cart_provider.dart';

class TotalsSummary extends ConsumerWidget {
  const TotalsSummary({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    if (cart.isEmpty) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _row('Subtotal', cart.subtotal, context),
          if (cart.totalDiscount > 0)
            _row('Discount', -cart.totalDiscount, context,
                color: Colors.green),
          _row('Tax', cart.totalTax, context),
          const Divider(height: 12),
          _row(
            'Grand Total',
            cart.grandTotal,
            context,
            isBold: true,
            color: colorScheme.primary,
          ),
        ],
      ),
    );
  }

  Widget _row(
    String label,
    double amount,
    BuildContext context, {
    bool isBold = false,
    Color? color,
  }) {
    final style = (isBold
            ? Theme.of(context).textTheme.titleMedium
            : Theme.of(context).textTheme.bodyMedium)
        ?.copyWith(
      fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
      color: color,
    );
    final sign = amount < 0 ? '-' : '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(
            '$sign₹${amount.abs().toStringAsFixed(2)}',
            style: style,
          ),
        ],
      ),
    );
  }
}
