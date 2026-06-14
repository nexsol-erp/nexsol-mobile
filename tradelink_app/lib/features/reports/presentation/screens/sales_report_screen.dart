import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../shared/widgets/app_error_view.dart';
import '../../../../shared/widgets/app_loading.dart';
import '../../domain/models/report_filter.dart';
import '../../domain/models/sales_report_item.dart';
import '../providers/report_providers.dart';
import '../widgets/branch_filter_dropdown.dart';
import '../widgets/date_range_filter_bar.dart';

class SalesReportScreen extends ConsumerStatefulWidget {
  const SalesReportScreen({super.key});

  @override
  ConsumerState<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends ConsumerState<SalesReportScreen> {
  static final _money = NumberFormat('#,##0.00');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = ref.read(authNotifierProvider);
      final filter = ReportFilter.today().withBranch(auth.defaultBranch?.branchCode ?? '');
      ref.read(salesReportProvider.notifier).load(filter);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(salesReportProvider);
    final branches = ref.watch(authNotifierProvider.select((s) => s.branches));
    final filter = state.filter ?? ReportFilter.today();

    return Scaffold(
      appBar: AppBar(title: const Text('Item Sales Report')),
      body: Column(
        children: [
          const SizedBox(height: 12),
          DateRangeFilterBar(
            filter: filter,
            onChanged: (f) => ref.read(salesReportProvider.notifier).load(f),
          ),
          const SizedBox(height: 8),
          BranchFilterDropdown(
            branches: branches,
            selectedCode: filter.branchCode,
            onChanged: (code) => ref
                .read(salesReportProvider.notifier)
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

  Widget _buildBody(SalesReportState state, ReportFilter filter) {
    if (state.isLoading) return const AppLoading();

    if (state.error != null && state.items.isEmpty) {
      return AppErrorView(
        message: state.error!,
        onRetry: () => ref.read(salesReportProvider.notifier).load(filter),
      );
    }

    if (state.items.isEmpty) {
      return const Center(child: Text('No records found for the selected period.'));
    }

    return ListView.builder(
      itemCount: state.items.length + (state.hasMore || state.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == state.items.length) {
          return _LoadMoreButton(
            isLoading: state.isLoadingMore,
            onTap: () => ref.read(salesReportProvider.notifier).loadMore(),
          );
        }
        return _SalesItemTile(item: state.items[index], money: _money);
      },
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.totalElements, required this.grandTotal});

  final int totalElements;
  final double grandTotal;

  static final _money = NumberFormat('#,##0.00');

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      color: colorScheme.surfaceContainerLow,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          _Chip(label: 'Items', value: totalElements.toString()),
          const SizedBox(width: 16),
          _Chip(label: 'Total Sales', value: '₹${_money.format(grandTotal)}'),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: colorScheme.onSurfaceVariant)),
        Text(value,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _SalesItemTile extends StatelessWidget {
  const _SalesItemTile({required this.item, required this.money});

  final SalesReportItem item;
  final NumberFormat money;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final profitColor = item.totalProfit >= 0 ? Colors.green.shade700 : colorScheme.error;
    return ListTile(
      dense: true,
      title: Text(
        item.itemName.isNotEmpty ? item.itemName : '—',
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Row(
        children: [
          Text(
            'Purchase ₹${money.format(item.totalPurchase)}',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(width: 8),
          Text(
            'Profit ₹${money.format(item.totalProfit)}',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: profitColor, fontWeight: FontWeight.w500),
          ),
        ],
      ),
      trailing: Text(
        '₹${money.format(item.totalSales)}',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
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
