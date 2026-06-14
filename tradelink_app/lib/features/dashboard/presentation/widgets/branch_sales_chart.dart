import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../domain/models/branch_sales_item.dart';
import '../providers/branch_sales_provider.dart';

class BranchSalesChart extends ConsumerStatefulWidget {
  const BranchSalesChart({super.key});

  @override
  ConsumerState<BranchSalesChart> createState() => _BranchSalesChartState();
}

class _BranchSalesChartState extends ConsumerState<BranchSalesChart> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(branchSalesProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(branchSalesProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Today's Branch Sales",
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      if (!state.isLoading && state.items.isNotEmpty)
                        Text(
                          'Total ₹${NumberFormat('#,##0.00').format(state.grandTotal)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  tooltip: 'Refresh',
                  onPressed: () => ref.read(branchSalesProvider.notifier).load(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildBody(state, colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BranchSalesState state, ColorScheme colorScheme) {
    if (state.isLoading) {
      return const SizedBox(
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.error != null) {
      return SizedBox(
        height: 80,
        child: Center(
          child: Text(
            'Could not load sales data',
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
          ),
        ),
      );
    }

    if (state.items.isEmpty) {
      return SizedBox(
        height: 80,
        child: Center(
          child: Text(
            'No sales recorded today',
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
          ),
        ),
      );
    }

    return _BarChartView(items: state.items, colorScheme: colorScheme);
  }
}

class _BarChartView extends StatelessWidget {
  const _BarChartView({required this.items, required this.colorScheme});

  final List<BranchSalesItem> items;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    final castedItems = items;
    final maxVal = castedItems.fold<double>(
        0, (m, i) => i.totalSales > m ? i.totalSales : m);
    final barColors = _barColors(colorScheme);

    return SizedBox(
      height: 180,
      child: BarChart(
        BarChartData(
          maxY: maxVal * 1.25,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxVal > 0 ? maxVal / 4 : 1000,
            getDrawingHorizontalLine: (_) => FlLine(
              color: colorScheme.outlineVariant.withAlpha(80),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 52,
                getTitlesWidget: (value, meta) {
                  if (value == 0) return const SizedBox.shrink();
                  return Text(
                    _compactMoney(value),
                    style: TextStyle(
                      fontSize: 10,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= castedItems.length) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    child: Transform.rotate(
                      angle: -0.7,
                      child: Text(
                        castedItems[idx].branchCode,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
          ),
          barGroups: List.generate(castedItems.length, (i) {
            final item = castedItems[i];
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: item.totalSales,
                  color: barColors[i % barColors.length],
                  width: _barWidth(castedItems.length),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            );
          }),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => colorScheme.inverseSurface,
              tooltipRoundedRadius: 8,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final item = castedItems[group.x];
                return BarTooltipItem(
                  '${item.branchCode}\n₹${NumberFormat('#,##0.00').format(item.totalSales)}',
                  TextStyle(
                    color: colorScheme.onInverseSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  double _barWidth(int count) {
    if (count <= 3) return 32;
    if (count <= 6) return 24;
    return 16;
  }

  String _compactMoney(double value) {
    if (value >= 100000) return '${(value / 100000).toStringAsFixed(1)}L';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(0)}K';
    return value.toStringAsFixed(0);
  }

  List<Color> _barColors(ColorScheme cs) => [
        cs.primary,
        cs.secondary,
        cs.tertiary,
        const Color(0xFF2E7D32),
        const Color(0xFFBF360C),
        const Color(0xFF6A1B9A),
      ];
}
