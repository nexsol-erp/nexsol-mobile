import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/constants.dart';
import '../../../../router/app_router.dart';
import '../../../../shared/widgets/permission_guard.dart';

class ReportsMenuScreen extends ConsumerWidget {
  const ReportsMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checker = ref.watch(permissionCheckerProvider);
    final colorScheme = Theme.of(context).colorScheme;

    final reports = visibleReportEntries((permission) => checker.has(permission));

    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: reports.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline_rounded,
                      size: 48, color: colorScheme.outlineVariant),
                  const SizedBox(height: 12),
                  Text(
                    'No reports available',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: reports.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final r = reports[index];
                return _ReportCard(entry: r, onTap: () => context.push(r.route));
              },
            ),
    );
  }
}

List<ReportMenuEntry> visibleReportEntries(bool Function(String permission) hasPermission) {
  return [
    const ReportMenuEntry(
      title: 'Sales Summary',
      subtitle: 'Bill-wise sales transactions',
      icon: Icons.receipt_long_rounded,
      color: Color(0xFF1565C0),
      route: AppRoutes.cashCollection,
      permissions: [Permissions.salesReport, Permissions.purchaseReport],
    ),
    const ReportMenuEntry(
      title: 'Branch Stock',
      subtitle: 'Current stock levels by branch',
      icon: Icons.inventory_2_rounded,
      color: Color(0xFF6A1B9A),
      route: AppRoutes.stockReport,
      permissions: [Permissions.stockReport, Permissions.purchaseReport],
    ),
    const ReportMenuEntry(
      title: 'Branch Inventory Ledger',
      subtitle: 'Daily item-wise inventory movements',
      icon: Icons.account_balance_rounded,
      color: Color(0xFF00838F),
      route: AppRoutes.branchInventory,
      permissions: [Permissions.stockReport, Permissions.purchaseReport],
    ),
  ].where((entry) => entry.permissions.any(hasPermission)).toList();
}

class ReportMenuEntry {
  const ReportMenuEntry({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.route,
    required this.permissions,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String route;
  final List<String> permissions;
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.entry, required this.onTap});

  final ReportMenuEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: entry.color.withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(entry.icon, color: entry.color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.title,
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(entry.subtitle,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            )),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colorScheme.outlineVariant),
            ],
          ),
        ),
      ),
    );
  }
}
