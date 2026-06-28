import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../shared/ring_chart.dart';
import '../../state/providers.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(allTransactionsProvider).valueOrNull ?? const <Txn>[];
    final catMap = ref.watch(categoryMapProvider);
    final summary = ref.watch(monthSummaryProvider);

    // Spend by category (current month) for the ring.
    final segments = <RingSegment>[];
    final catRows = <({String name, String icon, Color color, int cents})>[];
    summary.spendByCategory.forEach((catId, cents) {
      final c = catMap[catId];
      final color = c != null ? Color(c.color) : AppColors.textMuted;
      segments.add(RingSegment(cents.toDouble(), color, c?.name ?? 'Sonstiges'));
      catRows.add((name: c?.name ?? 'Sonstiges', icon: c?.icon ?? '💸', color: color, cents: cents));
    });
    catRows.sort((a, b) => b.cents.compareTo(a.cents));

    // Last 6 months income vs expense bars.
    final now = DateTime.now();
    final months = List.generate(6, (i) {
      final d = DateTime(now.year, now.month - (5 - i));
      return (year: d.year, month: d.month, label: DateFormat('MMM', 'de').format(d));
    });
    final bars = <({String label, int income, int expense})>[];
    for (final m in months) {
      int inc = 0, exp = 0;
      for (final t in all) {
        if (t.date.year == m.year && t.date.month == m.month) {
          if (t.type == 'income') inc += t.amountCents;
          if (t.type == 'expense') exp += t.amountCents;
        }
      }
      bars.add((label: m.label, income: inc, expense: exp));
    }
    final maxBar = bars.fold<int>(1,
        (mx, b) => [mx, b.income, b.expense].reduce((a, c) => a > c ? a : c));

    return Scaffold(
      appBar: AppBar(title: const Text('Statistiken')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const Text('Ausgaben nach Kategorie',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: RingChart(
              size: 220,
              segments: segments,
              emptyCta: 'Noch keine Daten',
              center: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(Money.format(summary.expenseCents),
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold)),
                  const Text('diesen Monat',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final r in catRows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Text(r.icon),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(r.name)),
                  Text(Money.format(r.cents),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
          const Text('Einnahmen vs. Ausgaben (6 Monate)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxBar * 1.2 / 100,
                barTouchData: BarTouchData(enabled: false),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= bars.length) return const SizedBox();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(bars[i].label,
                              style: const TextStyle(
                                  color: AppColors.textMuted, fontSize: 11)),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < bars.length; i++)
                    BarChartGroupData(x: i, barsSpace: 4, barRods: [
                      BarChartRodData(
                          toY: bars[i].income / 100,
                          color: AppColors.success,
                          width: 9,
                          borderRadius: BorderRadius.circular(2)),
                      BarChartRodData(
                          toY: bars[i].expense / 100,
                          color: AppColors.danger,
                          width: 9,
                          borderRadius: BorderRadius.circular(2)),
                    ]),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              _Legend(color: AppColors.success, label: 'Einnahmen'),
              SizedBox(width: AppSpacing.lg),
              _Legend(color: AppColors.danger, label: 'Ausgaben'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 10, height: 10, color: color),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
      ],
    );
  }
}
