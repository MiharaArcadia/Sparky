import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../shared/ring_chart.dart';
import '../../state/providers.dart';
import 'savings_engine.dart';

class SavingsScreen extends ConsumerWidget {
  const SavingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final summary = ref.watch(monthSummaryProvider);
    final catMap = ref.watch(categoryMapProvider);
    final goals = ref.watch(savingGoalsProvider).valueOrNull ?? const <SavingGoal>[];

    final spendByName = <String, int>{};
    summary.spendByCategory.forEach((catId, cents) {
      final name = catMap[catId]?.name ?? 'Sonstiges';
      spendByName[name] = (spendByName[name] ?? 0) + cents;
    });

    final analysis = analyzeSpending(
      netIncomeCents: settings.netIncomeCents,
      spendByCategoryName: spendByName,
    );

    final savedTotal = goals.fold<int>(0, (a, g) => a + g.currentAmountCents);
    final emergencyTarget = emergencyFundTargetCents(settings.netIncomeCents);

    return Scaffold(
      appBar: AppBar(title: const Text('Spar-Coach')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addGoal(context, ref),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          if (settings.netIncomeCents <= 0)
            _Hint(
              'Hinterlege dein Netto-Einkommen in den Einstellungen, damit der '
              'Spar-Coach konkrete Empfehlungen geben kann.',
            ),

          if (analysis.findings.where((f) => f.isOver).isNotEmpty) ...[
            const Text('Einsparpotenzial',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: AppSpacing.sm),
            for (final f in analysis.findings.where((f) => f.isOver))
              _FindingCard(
                text: settings.strings.savingTip(
                    f.category, f.realPercent, f.targetPercent, f.potentialSaveCents),
              ),
            const SizedBox(height: AppSpacing.lg),
          ],

          // Emergency fund
          if (emergencyTarget > 0) ...[
            const Text('Notfall-Fonds',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: AppSpacing.sm),
            _ProgressCard(
              label: '3 Monatsgehälter',
              current: savedTotal,
              target: emergencyTarget,
              color: AppColors.primary,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Sparziele',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text('${goals.length} aktiv',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (goals.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text('Noch keine Sparziele. Tippe auf + um eins anzulegen.',
                  style: TextStyle(color: AppColors.textMuted)),
            )
          else
            for (final g in goals) _GoalCard(goal: g),
        ],
      ),
    );
  }

  Future<void> _addGoal(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Neues Sparziel'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(hintText: 'Name (z.B. Urlaub)')),
            const SizedBox(height: AppSpacing.sm),
            TextField(
                controller: targetCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'Zielbetrag')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Abbrechen')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Anlegen')),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await ref.read(databaseProvider).insertSavingGoal(SavingGoalsCompanion.insert(
            name: nameCtrl.text.trim(),
            targetAmountCents: Money.parseToCents(targetCtrl.text),
          ));
    }
  }
}

class _Hint extends StatelessWidget {
  final String text;
  const _Hint(this.text);
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.lg),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.button),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
        ),
        child: Row(children: [
          const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ]),
      );
}

class _FindingCard extends StatelessWidget {
  final String text;
  const _FindingCard({required this.text});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
        child: Row(children: [
          const Text('💡', style: TextStyle(fontSize: 18)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ]),
      );
}

class _ProgressCard extends StatelessWidget {
  final String label;
  final int current;
  final int target;
  final Color color;
  const _ProgressCard(
      {required this.label,
      required this.current,
      required this.target,
      required this.color});

  @override
  Widget build(BuildContext context) {
    final ratio = target == 0 ? 0.0 : (current / target).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('${(ratio * 100).round()} %',
              style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        ]),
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
        const SizedBox(height: AppSpacing.sm),
        Text('${Money.format(current)} von ${Money.format(target)}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ]),
    );
  }
}

class _GoalCard extends ConsumerWidget {
  final SavingGoal goal;
  const _GoalCard({required this.goal});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ratio = goal.targetAmountCents == 0
        ? 0.0
        : (goal.currentAmountCents / goal.targetAmountCents).clamp(0.0, 1.0);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(children: [
        SizedBox(
          width: 64,
          height: 64,
          child: RingChart(
            size: 64,
            segments: [
              RingSegment(goal.currentAmountCents.toDouble(), Color(goal.color), ''),
              RingSegment((goal.targetAmountCents - goal.currentAmountCents)
                      .clamp(0, goal.targetAmountCents)
                      .toDouble(),
                  AppColors.surface2, ''),
            ],
            center: Text('${(ratio * 100).round()}%',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${goal.icon} ${goal.name}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('${Money.format(goal.currentAmountCents)} / ${Money.format(goal.targetAmountCents)}',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ]),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline, color: AppColors.success),
          onPressed: () => _addToGoal(context, ref),
        ),
      ]),
    );
  }

  Future<void> _addToGoal(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Einzahlung: ${goal.name}'),
        content: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: 'Betrag')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Abbrechen')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hinzufügen')),
        ],
      ),
    );
    if (ok == true) {
      final add = Money.parseToCents(ctrl.text);
      await ref.read(databaseProvider).updateSavingGoal(
            goal.copyWith(currentAmountCents: goal.currentAmountCents + add),
          );
    }
  }
}
