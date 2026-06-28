import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../state/providers.dart';
import 'add_transaction_sheet.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String _query = '';
  String _typeFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(allTransactionsProvider).valueOrNull ?? const <Txn>[];
    final catMap = ref.watch(categoryMapProvider);

    final filtered = all.where((t) {
      if (_typeFilter != 'all' && t.type != _typeFilter) return false;
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      final cat = catMap[t.categoryId]?.name.toLowerCase() ?? '';
      final note = t.note?.toLowerCase() ?? '';
      return cat.contains(q) || note.contains(q);
    }).toList();

    // Group by day.
    final groups = <String, List<Txn>>{};
    for (final t in filtered) {
      final key = DateFormat('EEEE, d. MMMM y', 'de').format(t.date);
      groups.putIfAbsent(key, () => []).add(t);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Transaktionen')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => AddTransactionSheet.show(context),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Suche (Notiz, Kategorie)',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              children: [
                for (final f in const [
                  ('all', 'Alle'),
                  ('expense', 'Ausgaben'),
                  ('income', 'Einnahmen'),
                  ('transfer', 'Transfers'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(f.$2),
                      selected: _typeFilter == f.$1,
                      onSelected: (_) => setState(() => _typeFilter = f.$1),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text('Keine Transaktionen.',
                        style: TextStyle(color: AppColors.textMuted)))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 96),
                    children: [
                      for (final entry in groups.entries) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm),
                          child: Text(entry.key,
                              style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                        ),
                        for (final t in entry.value)
                          _DismissibleTxn(txn: t, category: catMap[t.categoryId]),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _DismissibleTxn extends ConsumerWidget {
  final Txn txn;
  final Category? category;
  const _DismissibleTxn({required this.txn, this.category});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isIncome = txn.type == 'income';
    final isTransfer = txn.type == 'transfer';
    final color = isIncome
        ? AppColors.success
        : isTransfer
            ? AppColors.warning
            : AppColors.danger;
    final sign = isIncome ? '+' : (isTransfer ? '' : '-');

    return Dismissible(
      key: ValueKey('txn-${txn.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
        child: const Icon(Icons.delete_outline, color: AppColors.danger),
      ),
      onDismissed: (_) async {
        final db = ref.read(databaseProvider);
        await db.deleteTransaction(txn.id);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Transaktion gelöscht'),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Rückgängig',
              onPressed: () => db.insertTransaction(TransactionsCompanion.insert(
                accountId: txn.accountId,
                categoryId: Value(txn.categoryId),
                amountCents: txn.amountCents,
                type: txn.type,
                date: txn.date,
                note: Value(txn.note),
                isRecurring: Value(txn.isRecurring),
                recurringInterval: Value(txn.recurringInterval),
                tags: Value(txn.tags),
              )),
            ),
          ),
        );
      },
      child: ListTile(
        onTap: () => AddTransactionSheet.show(context, existing: txn),
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: AppColors.surface2,
          child: Text(isIncome ? '💰' : (category?.icon ?? '💸'),
              style: const TextStyle(fontSize: 18)),
        ),
        title: Text(isIncome ? 'Einnahme' : (category?.name ?? 'Ausgabe')),
        subtitle: txn.note != null
            ? Text(txn.note!, maxLines: 1, overflow: TextOverflow.ellipsis)
            : null,
        trailing: Text('$sign${Money.format(txn.amountCents)}',
            style: TextStyle(fontWeight: FontWeight.bold, color: color)),
      ),
    );
  }
}
