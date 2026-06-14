import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../router/app_router.dart';
import '../providers/cart_provider.dart';
import '../widgets/cart_item_card.dart';
import '../widgets/item_search_bar.dart';
import '../widgets/payment_mode_selector.dart';
import '../widgets/totals_summary.dart';

class PosScreen extends ConsumerWidget {
  const PosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);

    // Navigate to bill preview when save succeeds.
    ref.listen<CartState>(cartProvider, (prev, next) {
      if (next.isSaved && next.savedBill != null) {
        context.push(AppRoutes.billPreview, extra: next.savedBill);
        ref.read(cartProvider.notifier).resetSaveStatus();
      }
      if (next.saveStatus == SaveStatus.error &&
          next.saveError != null &&
          next.saveError != prev?.saveError) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(next.saveError!),
              backgroundColor: Theme.of(context).colorScheme.error,
              behavior: SnackBarBehavior.floating,
              action: SnackBarAction(
                label: 'Retry',
                textColor: Colors.white,
                onPressed: () {
                  final auth = ref.read(authNotifierProvider);
                  ref.read(cartProvider.notifier).saveBill(auth);
                },
              ),
            ),
          );
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('POS Billing'),
            if (cart.itemCount > 0) ...[
              const SizedBox(width: 8),
              Badge(
                label: Text('${cart.itemCount}'),
                child: const SizedBox(width: 4),
              ),
            ],
          ],
        ),
        actions: [
          if (!cart.isEmpty)
            TextButton.icon(
              onPressed: () => _confirmClear(context, ref),
              icon: const Icon(Icons.delete_sweep_rounded, size: 18),
              label: const Text('Clear'),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          const ItemSearchBar(),
          const Divider(height: 1),
          Expanded(
            child: cart.isEmpty
                ? const _EmptyCartView()
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 4, bottom: 8),
                    itemCount: cart.items.length,
                    itemBuilder: (_, i) => CartItemCard(item: cart.items[i]),
                  ),
          ),
          if (!cart.isEmpty) ...[
            const Divider(height: 1),
            const PaymentModeSelector(),
            const TotalsSummary(),
            _ActionBar(cart: cart),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Clear Cart'),
        content: const Text('Remove all items from the cart?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) ref.read(cartProvider.notifier).clearCart();
  }
}

// ─── Empty cart view ──────────────────────────────────────────────────────────

class _EmptyCartView extends StatelessWidget {
  const _EmptyCartView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.shopping_cart_outlined,
              size: 72,
              color: Theme.of(context).colorScheme.outlineVariant),
          const SizedBox(height: 16),
          Text('Cart is empty',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  )),
          const SizedBox(height: 8),
          Text('Search for items above to add them.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  )),
        ],
      ),
    );
  }
}

// ─── Action bar ───────────────────────────────────────────────────────────────

class _ActionBar extends ConsumerWidget {
  const _ActionBar({required this.cart});

  final CartState cart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSaving = cart.isSaving;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          children: [
            // Grand total pill
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Total',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                          )),
                  Text(
                    '₹${cart.grandTotal.toStringAsFixed(2)}',
                    style:
                        Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onPrimaryContainer,
                            ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            // Save Bill button
            Expanded(
              child: FilledButton.icon(
                onPressed: isSaving
                    ? null
                    : () {
                        final auth = ref.read(authNotifierProvider);
                        ref.read(cartProvider.notifier).saveBill(auth);
                      },
                icon: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.receipt_long_rounded),
                label: Text(isSaving ? 'Saving…' : 'Save Bill'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
