import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/constants.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../theme/app_colors.dart';
import '../providers/dashboard_provider.dart';
import '../providers/branch_sales_provider.dart';
import '../widgets/branch_sales_chart.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/menu_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuItems = ref.watch(visibleMenuItemsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(appName),
        elevation: 0,
        scrolledUnderElevation: 1,
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _confirmLogout(context, ref),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(authNotifierProvider.notifier).checkSession();
          await ref.read(branchSalesProvider.notifier).load();
        },
        child: CustomScrollView(
          slivers: [
            // ── Header ─────────────────────────────────────────────────
            const SliverToBoxAdapter(child: DashboardHeader()),

            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            // ── Branch sales chart ─────────────────────────────────────
            const SliverToBoxAdapter(child: BranchSalesChart()),

            const SliverToBoxAdapter(child: SizedBox(height: 8)),

            // ── Section label ──────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text(
                  'Quick Access',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                ),
              ),
            ),

            // ── Menu grid ──────────────────────────────────────────────
            if (menuItems.isEmpty)
              SliverFillRemaining(
                child: _NoPermissionsView(
                  onLogout: () => _confirmLogout(context, ref),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _crossAxisCount(context),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.05,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = menuItems[index];
                      return MenuCard(
                        item: item,
                        onTap: () => context.push(item.route),
                      );
                    },
                    childCount: menuItems.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 2 columns on phone, 3 on tablet/large screens.
  int _crossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= 600 ? 3 : 2;
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref.read(authNotifierProvider.notifier).logout();
    }
  }
}

// ─── Empty state ──────────────────────────────────────────────────────────────

class _NoPermissionsView extends StatelessWidget {
  const _NoPermissionsView({required this.onLogout});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'No modules available',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Your account does not have access to any\nmodules. Contact your administrator.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 28),
            OutlinedButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Logout'),
            ),
          ],
        ),
      ),
    );
  }
}
