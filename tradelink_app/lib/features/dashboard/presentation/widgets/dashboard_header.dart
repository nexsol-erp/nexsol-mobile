import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../shared/models/branch.dart';

class DashboardHeader extends ConsumerWidget {
  const DashboardHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final username = authState.user?.username ?? 'User';
    final greeting = _greeting();
    final dateStr =
        DateFormat('EEEE, d MMM yyyy').format(DateTime.now());

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.primary,
            colorScheme.primary.withAlpha(200),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Greeting + date row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$greeting,',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white70,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _capitalise(username),
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
              // Avatar circle
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white24,
                child: Text(
                  username.isNotEmpty
                      ? username[0].toUpperCase()
                      : 'U',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 20,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Date chip
          Row(
            children: [
              const Icon(Icons.calendar_today_rounded,
                  size: 14, color: Colors.white70),
              const SizedBox(width: 6),
              Text(
                dateStr,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                    ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Branch chip
          if (authState.defaultBranch != null)
            _BranchChip(
              branch: authState.defaultBranch!,
              canChange: authState.branches.length > 1,
              onChangeTap: authState.branches.length > 1
                  ? () => _showBranchPicker(context, ref, authState.branches)
                  : null,
            ),
        ],
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _capitalise(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

  void _showBranchPicker(
    BuildContext context,
    WidgetRef ref,
    List<Branch> branches,
  ) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _BranchPickerSheet(branches: branches, ref: ref),
    );
  }
}

class _BranchChip extends StatelessWidget {
  const _BranchChip({
    required this.branch,
    required this.canChange,
    this.onChangeTap,
  });

  final Branch branch;
  final bool canChange;
  final VoidCallback? onChangeTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onChangeTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white24,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.store_rounded, size: 14, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              branch.branchName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (canChange) ...[
              const SizedBox(width: 4),
              const Icon(Icons.unfold_more_rounded,
                  size: 14, color: Colors.white70),
            ],
          ],
        ),
      ),
    );
  }
}

class _BranchPickerSheet extends ConsumerWidget {
  const _BranchPickerSheet({required this.branches, required this.ref});

  final List<Branch> branches;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final currentBranch =
        widgetRef.watch(authNotifierProvider.select((s) => s.defaultBranch));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 12),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            'Switch Branch',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        ...branches.map(
          (b) => ListTile(
            leading: const Icon(Icons.store_rounded),
            title: Text(b.branchName),
            subtitle: Text(b.branchCode),
            trailing: currentBranch?.branchCode == b.branchCode
                ? Icon(Icons.check_circle_rounded,
                    color: Theme.of(context).colorScheme.primary)
                : null,
            onTap: () {
              widgetRef
                  .read(authNotifierProvider.notifier)
                  .setDefaultBranch(b);
              Navigator.pop(context);
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
