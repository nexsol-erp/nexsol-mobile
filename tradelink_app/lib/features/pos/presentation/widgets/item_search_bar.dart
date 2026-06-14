import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../router/app_router.dart';
import '../../domain/models/item_with_stock.dart';
import '../providers/cart_provider.dart';
import '../providers/item_search_provider.dart';

class ItemSearchBar extends ConsumerStatefulWidget {
  const ItemSearchBar({super.key});

  @override
  ConsumerState<ItemSearchBar> createState() => _ItemSearchBarState();
}

class _ItemSearchBarState extends ConsumerState<ItemSearchBar> {
  final _ctrl = TextEditingController();
  final _focusNode = FocusNode();
  bool _showResults = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() => _showResults = _focusNode.hasFocus &&
          _ctrl.text.trim().length >= 2);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() => _showResults = value.trim().length >= 2);
    ref.read(itemSearchProvider.notifier).search(value);
  }

  void _selectItem(ItemWithStock item) {
    ref.read(cartProvider.notifier).addItem(item);
    _ctrl.clear();
    ref.read(itemSearchProvider.notifier).clear();
    setState(() => _showResults = false);
    _focusNode.unfocus();
  }

  void _clearSearch() {
    _ctrl.clear();
    ref.read(itemSearchProvider.notifier).clear();
    setState(() => _showResults = false);
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(itemSearchProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Search input + scan button ────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  focusNode: _focusNode,
                  onChanged: _onChanged,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search item by name or code…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _ctrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: _clearSearch,
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Barcode scan button
              IconButton.filled(
                tooltip: 'Scan barcode',
                icon: const Icon(Icons.qr_code_scanner_rounded),
                onPressed: () => context.push(AppRoutes.barcodeScanner),
              ),
            ],
          ),
        ),

        // ── Results panel ─────────────────────────────────────────────
        if (_showResults)
          Container(
            constraints: const BoxConstraints(maxHeight: 240),
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(25),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: searchState.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Search failed. Try again.',
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error),
                ),
              ),
              data: (items) => items.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No items found'),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: items.length,
                      itemBuilder: (_, i) => _SearchResultTile(
                        item: items[i],
                        onTap: () => _selectItem(items[i]),
                      ),
                    ),
            ),
          ),
      ],
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({required this.item, required this.onTap});

  final ItemWithStock item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.itemName,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                  Text(
                    '${item.unitName} · Tax ${item.taxRate.toStringAsFixed(0)}%'
                    '${item.stockQty > 0 ? ' · Stock ${item.stockQty.toStringAsFixed(0)}' : ''}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
            Text(
              '₹${item.standardPrice.toStringAsFixed(2)}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.primary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
