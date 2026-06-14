import 'package:flutter/material.dart';
import '../../domain/models/report_filter.dart';

class DateRangeFilterBar extends StatelessWidget {
  const DateRangeFilterBar({
    super.key,
    required this.filter,
    required this.onChanged,
  });

  final ReportFilter filter;
  final ValueChanged<ReportFilter> onChanged;

  Future<void> _pickRange(BuildContext context) async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: filter.from, end: filter.to),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx),
        child: child!,
      ),
    );
    if (range != null) {
      onChanged(filter.withDateRange(range.start, range.end));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Preset chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _PresetChip(
                label: 'Today',
                selected: _isPreset(ReportFilter.today()),
                onTap: () => onChanged(ReportFilter.today()),
              ),
              const SizedBox(width: 8),
              _PresetChip(
                label: 'This Week',
                selected: _isPreset(ReportFilter.thisWeek()),
                onTap: () => onChanged(ReportFilter.thisWeek()),
              ),
              const SizedBox(width: 8),
              _PresetChip(
                label: 'This Month',
                selected: _isPreset(ReportFilter.thisMonth()),
                onTap: () => onChanged(ReportFilter.thisMonth()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Date range display + picker button
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: InkWell(
            onTap: () => _pickRange(context),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                border: Border.all(color: colorScheme.outline.withAlpha(128)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_month_rounded,
                      size: 18, color: colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${filter.fromDisplay}  →  ${filter.toDisplay}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  Icon(Icons.arrow_drop_down_rounded,
                      color: colorScheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  bool _isPreset(ReportFilter preset) =>
      filter.fromStr == preset.fromStr && filter.toStr == preset.toStr;
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}
