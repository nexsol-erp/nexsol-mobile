import 'package:flutter/material.dart';
import '../../../../shared/models/branch.dart';

class BranchFilterDropdown extends StatelessWidget {
  const BranchFilterDropdown({
    super.key,
    required this.branches,
    required this.selectedCode,
    required this.onChanged,
  });

  final List<Branch> branches;
  final String? selectedCode;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    if (branches.length <= 1) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DropdownButtonFormField<String>(
        value: selectedCode?.isEmpty == true ? null : selectedCode,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.store_rounded, size: 18),
          labelText: 'Branch',
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: colorScheme.outline.withAlpha(128)),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
        items: [
          const DropdownMenuItem<String>(
            value: null,
            child: Text('All Branches'),
          ),
          ...branches.map(
            (b) => DropdownMenuItem<String>(
              value: b.branchCode,
              child: Text('${b.branchCode} – ${b.branchName}'),
            ),
          ),
        ],
        onChanged: onChanged,
      ),
    );
  }
}
