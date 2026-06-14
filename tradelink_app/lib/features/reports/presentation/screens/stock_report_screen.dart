import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../shared/widgets/app_error_view.dart';
import '../../../../shared/widgets/app_loading.dart';
import '../../domain/models/report_filter.dart';
import '../../domain/models/stock_report_item.dart';
import '../providers/report_providers.dart';
import '../widgets/branch_filter_dropdown.dart';

class StockReportScreen extends ConsumerStatefulWidget {
  const StockReportScreen({super.key});

  @override
  ConsumerState<StockReportScreen> createState() => _StockReportScreenState();
}

class _StockReportScreenState extends ConsumerState<StockReportScreen> {
  static final _qty = NumberFormat('#,##0.##');

  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = ref.read(authNotifierProvider);
      final filter = ReportFilter.today().withBranch(auth.defaultBranch?.branchCode ?? '');
      ref.read(stockReportProvider.notifier).load(filter);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(stockReportProvider);
    final branches = ref.watch(authNotifierProvider.select((s) => s.branches));
    final filter = state.filter ?? ReportFilter.today();

    return Scaffold(
      appBar: AppBar(title: const Text('Branch Stock')),
      body: Column(
        children: [
          const SizedBox(height: 12),
          BranchFilterDropdown(
            branches: branches,
            selectedCode: filter.branchCode,
            onChanged: (code) => ref
                .read(stockReportProvider.notifier)
                .load(filter.withBranch(code ?? '')),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search item…',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          ref
                              .read(stockReportProvider.notifier)
                              .load(filter.withSearch(''));
                        },
                      )
                    : null,
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              onSubmitted: (q) => ref
                  .read(stockReportProvider.notifier)
                  .load(filter.withSearch(q)),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 12),

          if (!state.isLoading && state.items.isNotEmpty)
            _SummaryStrip(totalElements: state.totalElements),

          const Divider(height: 1),

          Expanded(child: _buildBody(state, filter)),
        ],
      ),
    );
  }

  Widget _buildBody(StockReportState state, ReportFilter filter) {
    if (state.isLoading) return const AppLoading();

    if (state.error != null && state.items.isEmpty) {
      return AppErrorView(
        message: state.error!,
        onRetry: () => ref.read(stockReportProvider.notifier).load(filter),
      );
    }

    if (state.items.isEmpty) {
      return const Center(child: Text('No stock records found.'));
    }

    return ListView.builder(
      itemCount: state.items.length + (state.hasMore || state.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == state.items.length) {
          return _LoadMoreButton(
            isLoading: state.isLoadingMore,
            onTap: () => ref.read(stockReportProvider.notifier).loadMore(),
          );
        }
        return _StockItemTile(item: state.items[index], qty: _qty);
      },
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.totalElements});

  final int totalElements;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      color: colorScheme.surfaceContainerLow,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Text(
        '$totalElements item${totalElements == 1 ? '' : 's'} found',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _StockItemTile extends StatelessWidget {
  const _StockItemTile({required this.item, required this.qty});

  final StockReportItem item;
  final NumberFormat qty;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLow = item.totalQty <= 0;
    return ListTile(
      dense: true,
      title: Text(
        item.itemName.isNotEmpty ? item.itemName : item.itemId,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        'ID: ${item.itemId}',
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: colorScheme.onSurfaceVariant),
      ),
      trailing: Text(
        qty.format(item.totalQty),
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 16,
          color: isLow ? colorScheme.error : colorScheme.onSurface,
        ),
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
