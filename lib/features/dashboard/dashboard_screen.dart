import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../shared/ring_chart.dart';
import '../../state/providers.dart';
import '../transactions/add_transaction_sheet.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final month = ref.watch(selectedMonthProvider);
    final summary = ref.watch(monthSummaryProvider);
    final catMap = ref.watch(categoryMapProvider);
    final txns = ref.watch(monthTransactionsProvider).valueOrNull ?? const <Txn>[];

    // Total monthly budget = sum of category limits.
    final totalBudget = catMap.values
        .fold<int>(0, (a, c) => a + (c.budgetLimitCents ?? 0));

    final segments = <RingSegment>[];
    summary.spendByCategory.forEach((catId, cents) {
      final c = catMap[catId];
      segments.add(RingSegment(
        cents.toDouble(),
        c != null ? Color(c.color) : AppColors.textMuted,
        c?.name ?? 'Sonstiges',
      ));
    });

    final now = DateTime.now();
    final greeting = settings.strings.greeting(settings.userName, now);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => AddTransactionSheet.show(context),
        icon: const Icon(Icons.add),
        label: const Text('Transaktion'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 96),
          children: [
            // Greeting + month selector
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(greeting,
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(DateFormat('MMMM yyyy', 'de')
                          .format(DateTime(month.year, month.month)),
                          style: const TextStyle(color: AppColors.textMuted)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => ref.read(selectedMonthProvider.notifier).state =
                      month.previous,
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  onPressed: () => ref.read(selectedMonthProvider.notifier).state =
                      month.next,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // Ring
            Center(
              child: RingChart(
                size: 240,
                segments: segments,
                emptyCta: settings.strings.emptyDashboard,
                onEmptyTap: () => AddTransactionSheet.show(context),
                center: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(Money.format(summary.expenseCents),
                        style: const TextStyle(
                            fontSize: 26, fontWeight: FontWeight.bold)),
                    const Text('ausgegeben',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    if (totalBudget > 0)
                      Text('von ${Money.format(totalBudget)}',
                          style: const TextStyle(
                              color: AppColors.primary, fontSize: 12)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Income / expense tiles
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    icon: Icons.south_west,
                    label: 'Einnahmen',
                    value: Money.format(summary.incomeCents),
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _StatTile(
                    icon: Icons.north_east,
                    label: 'Ausgaben',
                    value: Money.format(summary.expenseCents),
                    color: AppColors.danger,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Remaining budget bar
            if (totalBudget > 0) ...[
              _BudgetBar(spent: summary.expenseCents, budget: totalBudget),
              const SizedBox(height: AppSpacing.md),
            ],

            // Budget warnings
            ..._warnings(context, ref, catMap, summary),

            const SizedBox(height: AppSpacing.sm),
            const Text('Letzte Transaktionen',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: AppSpacing.sm),
            if (txns.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text('Noch keine Transaktionen diesen Monat.',
                    style: TextStyle(color: AppColors.textMuted)),
              )
            else
              ...txns.take(5).map((t) => _TxnRow(txn: t, category: catMap[t.categoryId])),
          ],
        ),
      ),
    );
  }

  List<Widget> _warnings(BuildContext context, WidgetRef ref,
      Map<int, Category> catMap, MonthSummary summary) {
    final settings = ref.read(settingsProvider);
    final out = <Widget>[];
    summary.spendByCategory.forEach((catId, spent) {
      final c = catMap[catId];
      final limit = c?.budgetLimitCents;
      if (c == null || limit == null || limit <= 0) return;
      final pct = (spent / limit * 100).round();
      if (spent > limit) {
        out.add(_WarningCard(
          color: AppColors.danger,
          text: settings.strings.budgetExceeded(c.name, spent - limit),
        ));
      } else if (pct >= 80) {
        out.add(_WarningCard(
          color: AppColors.warning,
          text: settings.strings.budgetWarning(c.name, pct),
        ));
      }
    });
    return out;
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _StatTile(
      {required this.icon,
      required this.label,
      required this.value,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: AppSpacing.sm),
          Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}

class _BudgetBar extends StatelessWidget {
  final int spent;
  final int budget;
  const _BudgetBar({required this.spent, required this.budget});

  @override
  Widget build(BuildContext context) {
    final ratio = budget == 0 ? 0.0 : (spent / budget).clamp(0.0, 1.0);
    final remaining = budget - spent;
    final color = ratio >= 1
        ? AppColors.danger
        : ratio >= 0.8
            ? AppColors.warning
            : AppColors.success;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Restbudget',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              Text(Money.format(remaining),
                  style: TextStyle(fontWeight: FontWeight.bold, color: color)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: AppColors.surface2,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ],
      ),
    );
  }
}

class _WarningCard extends StatelessWidget {
  final Color color;
  final String text;
  const _WarningCard({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.button),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: color, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}

class _TxnRow extends StatelessWidget {
  final Txn txn;
  final Category? category;
  const _TxnRow({required this.txn, this.category});

  @override
  Widget build(BuildContext context) {
    final isIncome = txn.type == 'income';
    final color = isIncome ? AppColors.success : AppColors.danger;
    final icon = isIncome ? '💰' : (category?.icon ?? '💸');
    final title = isIncome ? 'Einnahme' : (category?.name ?? 'Ausgabe');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: AppColors.surface2,
        child: Text(icon, style: const TextStyle(fontSize: 18)),
      ),
      title: Text(title),
      subtitle: Text(
        '${DateFormat('d. MMM', 'de').format(txn.date)}'
        '${txn.note != null ? ' · ${txn.note}' : ''}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        '${isIncome ? '+' : '-'}${Money.format(txn.amountCents)}',
        style: TextStyle(fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}
