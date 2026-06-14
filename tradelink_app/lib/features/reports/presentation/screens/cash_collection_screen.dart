import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../shared/widgets/app_error_view.dart';
import '../../../../shared/widgets/app_loading.dart';
import '../../domain/models/cash_collection_item.dart';
import '../../domain/models/report_filter.dart';
import '../providers/report_providers.dart';
import '../widgets/branch_filter_dropdown.dart';
import '../widgets/date_range_filter_bar.dart';

class CashCollectionScreen extends ConsumerStatefulWidget {
  const CashCollectionScreen({super.key});

  @override
  ConsumerState<CashCollectionScreen> createState() => _CashCollectionScreenState();
}

class _CashCollectionScreenState extends ConsumerState<CashCollectionScreen> {
  static final _money = NumberFormat('#,##0.00');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = ref.read(authNotifierProvider);
      final filter = ReportFilter.today().withBranch(auth.defaultBranch?.branchCode ?? '');
      ref.read(cashCollectionProvider.notifier).load(filter);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cashCollectionProvider);
    final branches = ref.watch(authNotifierProvider.select((s) => s.branches));
    final filter = state.filter ?? ReportFilter.today();

    return Scaffold(
      appBar: AppBar(title: const Text('Sales Summary')),
      body: Column(
        children: [
          const SizedBox(height: 12),
          DateRangeFilterBar(
            filter: filter,
            onChanged: (f) => ref.read(cashCollectionProvider.notifier).load(f),
          ),
          const SizedBox(height: 8),
          BranchFilterDropdown(
            branches: branches,
            selectedCode: filter.branchCode,
            onChanged: (code) => ref
                .read(cashCollectionProvider.notifier)
                .load(filter.withBranch(code ?? '')),
          ),
          const SizedBox(height: 12),

          if (!state.isLoading && state.items.isNotEmpty)
            _SummaryStrip(
              totalElements: state.totalElements,
              grandTotal: state.grandTotal,
            ),

          const Divider(height: 1),

          Expanded(child: _buildBody(state, filter)),
        ],
      ),
    );
  }

  Widget _buildBody(CashCollectionState state, ReportFilter filter) {
    if (state.isLoading) return const AppLoading();

    if (state.error != null && state.items.isEmpty) {
      return AppErrorView(
        message: state.error!,
        onRetry: () => ref.read(cashCollectionProvider.notifier).load(filter),
      );
    }

    if (state.items.isEmpty) {
      return const Center(child: Text('No transactions found for the selected period.'));
    }

    return ListView.builder(
      itemCount: state.items.length + (state.hasMore || state.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == state.items.length) {
          return _LoadMoreButton(
            isLoading: state.isLoadingMore,
            onTap: () => ref.read(cashCollectionProvider.notifier).loadMore(),
          );
        }
        return _SalesTile(item: state.items[index], money: _money);
      },
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({
    required this.totalElements,
    required this.grandTotal,
  });

  final int totalElements;
  final double grandTotal;

  static final _m = NumberFormat('#,##0.00');

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      color: colorScheme.surfaceContainerLow,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bills',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant)),
              Text(totalElements.toString(),
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(width: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total Amount',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant)),
              Text('₹${_m.format(grandTotal)}',
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SalesTile extends StatelessWidget {
  const _SalesTile({required this.item, required this.money});

  final CashCollectionItem item;
  final NumberFormat money;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      dense: true,
      title: Text(
        item.voucherNumber.isNotEmpty ? item.voucherNumber : '—',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        [
          if (item.customerName.isNotEmpty) item.customerName,
          if (item.voucherDate.isNotEmpty) _formatDate(item.voucherDate),
        ].join('  ·  '),
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: colorScheme.onSurfaceVariant),
      ),
      trailing: Text(
        '₹${money.format(item.totalAmount)}',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }

  String _formatDate(String raw) {
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }
}

class _LoadMoreButton extends StatelessWidget {
  const _LoadMoreButton({required this.isLoading, required this.onTap});

  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: isLoading
            ? const CircularProgressIndicator()
            : OutlinedButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.expand_more_rounded),
                label: const Text('Load More'),
              ),
      ),
    );
  }
}
