import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../state/providers.dart';

int _yearlyCents(Subscription s) => switch (s.interval) {
      'weekly' => s.amountCents * 52,
      'yearly' => s.amountCents,
      _ => s.amountCents * 12,
    };

class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subs = ref.watch(subscriptionsProvider).valueOrNull ?? const <Subscription>[];
    final settings = ref.watch(settingsProvider);
    final yearlyTotal = subs.fold<int>(0, (a, s) => a + _yearlyCents(s));

    return Scaffold(
      appBar: AppBar(title: const Text('Abos')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addSub(context, ref),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          if (subs.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              margin: const EdgeInsets.only(bottom: AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Row(children: [
                const Text('🔁', style: TextStyle(fontSize: 28)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(settings.strings.subscriptionComment(subs.length, yearlyTotal),
                      style: const TextStyle(fontSize: 13)),
                ),
              ]),
            ),
          if (subs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
              child: Center(
                child: Text('Noch keine Abos. Tippe auf + zum Anlegen.',
                    style: TextStyle(color: AppColors.textMuted)),
              ),
            )
          else
            for (final s in subs) _SubCard(sub: s),
        ],
      ),
    );
  }

  Future<void> _addSub(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String interval = 'monthly';
    DateTime due = DateTime.now().add(const Duration(days: 30));

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: AppSpacing.xl,
          right: AppSpacing.xl,
          top: AppSpacing.xl,
        ),
        child: StatefulBuilder(
          builder: (ctx, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Neues Abo',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(hintText: 'Name (z.B. Netflix)')),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: 'Betrag')),
              const SizedBox(height: AppSpacing.md),
              Wrap(spacing: AppSpacing.sm, children: [
                for (final i in const [
                  ('weekly', 'Wöchentlich'),
                  ('monthly', 'Monatlich'),
                  ('yearly', 'Jährlich'),
                ])
                  ChoiceChip(
                    label: Text(i.$2),
                    selected: interval == i.$1,
                    onSelected: (_) => setState(() => interval = i.$1),
                  ),
              ]),
              const SizedBox(height: AppSpacing.sm),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Nächste Fälligkeit'),
                subtitle: Text(DateFormat('d. MMM y', 'de').format(due)),
                trailing: const Icon(Icons.calendar_today, size: 18),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: due,
                    firstDate: DateTime.now().subtract(const Duration(days: 365)),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => due = picked);
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Speichern')),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );

    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await ref.read(databaseProvider).insertSubscription(
            SubscriptionsCompanion.insert(
              name: nameCtrl.text.trim(),
              amountCents: Money.parseToCents(amountCtrl.text),
              interval: interval,
              nextDueDate: due,
            ),
          );
    }
  }
}

class _SubCard extends ConsumerWidget {
  final Subscription sub;
  const _SubCard({required this.sub});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final intervalLabel = switch (sub.interval) {
      'weekly' => '/Woche',
      'yearly' => '/Jahr',
      _ => '/Monat',
    };
    return Dismissible(
      key: ValueKey('sub-${sub.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: const Icon(Icons.delete_outline, color: AppColors.danger),
      ),
      onDismissed: (_) => ref.read(databaseProvider).deleteSubscription(sub.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(children: [
          Text(sub.icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(sub.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text('Nächste: ${DateFormat('d. MMM y', 'de').format(sub.nextDueDate)}',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              Text('${Money.format(_yearlyCents(sub))}/Jahr',
                  style: const TextStyle(color: AppColors.primary, fontSize: 12)),
            ]),
          ),
          Text('${Money.format(sub.amountCents)}$intervalLabel',
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }
}
