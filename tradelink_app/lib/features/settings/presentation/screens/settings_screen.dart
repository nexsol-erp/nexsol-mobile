import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../shared/models/branch.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final currentBranch = authState.defaultBranch;
    final branches = authState.branches;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionHeader('Branch'),
          ListTile(
            leading: const Icon(Icons.store_rounded),
            title: const Text('Current Branch'),
            subtitle: Text(
              currentBranch != null
                  ? '${currentBranch.branchName} (${currentBranch.branchCode})'
                  : 'Not selected',
            ),
            trailing: branches.length > 1
                ? const Icon(Icons.chevron_right)
                : null,
            onTap: branches.length > 1
                ? () => _showBranchPicker(context, ref, branches, currentBranch)
                : null,
          ),
          const Divider(height: 1),
          const _SectionHeader('Account'),
          ListTile(
            leading: const Icon(Icons.person_outline_rounded),
            title: const Text('Logged in as'),
            subtitle: Text(authState.user?.username ?? '—'),
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.logout_rounded,
                color: Theme.of(context).colorScheme.error),
            title: Text(
              'Logout',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            onTap: () => _confirmLogout(context, ref),
          ),
        ],
      ),
    );
  }

  void _showBranchPicker(
    BuildContext context,
    WidgetRef ref,
    List<Branch> branches,
    Branch? current,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => _BranchPickerSheet(
        branches: branches,
        currentBranch: current,
        onSelect: (branch) {
          Navigator.of(ctx).pop();
          ref.read(authNotifierProvider.notifier).setDefaultBranch(branch);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Branch changed to ${branch.branchName}')),
          );
        },
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(authNotifierProvider.notifier).logout();
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

class _BranchPickerSheet extends StatelessWidget {
  const _BranchPickerSheet({
    required this.branches,
    required this.currentBranch,
    required this.onSelect,
  });

  final List<Branch> branches;
  final Branch? currentBranch;
  final void Function(Branch) onSelect;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text(
              'Select Branch',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          const Divider(height: 1),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.5,
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: branches.length,
              separatorBuilder: (_, __) => const Divider(height: 1, indent: 20),
              itemBuilder: (_, i) {
                final branch = branches[i];
                final isSelected = branch.branchCode == currentBranch?.branchCode;
                return ListTile(
                  leading: Icon(
                    Icons.store_rounded,
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                        : null,
                  ),
                  title: Text(
                    branch.branchName,
                    style: isSelected
                        ? TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          )
                        : null,
                  ),
                  subtitle: Text('${branch.branchCode}'
                      '${branch.branchState.isNotEmpty ? ' · ${branch.branchState}' : ''}'),
                  trailing: isSelected
                      ? Icon(Icons.check_circle_rounded,
                          color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () => onSelect(branch),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              letterSpacing: 1.2,
            ),
      ),
    );
  }
}
