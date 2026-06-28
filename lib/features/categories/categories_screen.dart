import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../data/templates.dart';
import '../../state/providers.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider).valueOrNull ?? const <Category>[];
    final summary = ref.watch(monthSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kategorien'),
        actions: [
          IconButton(
            icon: const Icon(Icons.library_add_outlined),
            tooltip: 'Template laden',
            onPressed: () => _loadTemplate(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _editCategory(context, ref, null),
        child: const Icon(Icons.add),
      ),
      body: cats.isEmpty
          ? const Center(
              child: Text('Noch keine Kategorien.',
                  style: TextStyle(color: AppColors.textMuted)))
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                for (final c in cats)
                  _CategoryTile(
                    category: c,
                    spent: summary.spendByCategory[c.id] ?? 0,
                    onTap: () => _editCategory(context, ref, c),
                  ),
              ],
            ),
    );
  }

  Future<void> _loadTemplate(BuildContext context, WidgetRef ref) async {
    final key = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Text('Template laden',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            for (final e in CategoryTemplates.all.entries)
              ListTile(
                leading: Text(e.value.emoji, style: const TextStyle(fontSize: 22)),
                title: Text(e.value.title),
                subtitle: Text('${e.value.cats.length} Kategorien'),
                onTap: () => Navigator.pop(context, e.key),
              ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
    if (key != null) {
      await CategoryTemplates.apply(ref.read(databaseProvider), key);
    }
  }

  Future<void> _editCategory(
      BuildContext context, WidgetRef ref, Category? existing) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final iconCtrl = TextEditingController(text: existing?.icon ?? '💸');
    final budgetCtrl = TextEditingController(
        text: existing?.budgetLimitCents != null
            ? (existing!.budgetLimitCents! / 100).toStringAsFixed(2)
            : '');
    int color = existing?.color ?? AppColors.primary.toARGB32();

    final result = await showModalBottomSheet<bool>(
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
              Text(existing == null ? 'Neue Kategorie' : 'Kategorie bearbeiten',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: AppSpacing.lg),
              Row(children: [
                SizedBox(
                  width: 64,
                  child: TextField(
                    controller: iconCtrl,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24),
                    decoration: const InputDecoration(hintText: '💸'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(hintText: 'Name'),
                  ),
                ),
              ]),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: budgetCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    hintText: 'Monatsbudget (optional)'),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final col in AppColors.categoryPalette)
                    GestureDetector(
                      onTap: () => setState(() => color = col.toARGB32()),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: col,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: color == col.toARGB32()
                                ? AppColors.white
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(children: [
                if (existing != null)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                    onPressed: () async {
                      await ref.read(databaseProvider).deleteCategory(existing.id);
                      if (ctx.mounted) Navigator.pop(ctx, false);
                    },
                  ),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Speichern'),
                  ),
                ),
              ]),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );

    if (result == true && nameCtrl.text.trim().isNotEmpty) {
      final db = ref.read(databaseProvider);
      final budget = budgetCtrl.text.trim().isEmpty
          ? null
          : Money.parseToCents(budgetCtrl.text);
      if (existing == null) {
        await db.insertCategory(CategoriesCompanion.insert(
          name: nameCtrl.text.trim(),
          icon: Value(iconCtrl.text.trim().isEmpty ? '💸' : iconCtrl.text.trim()),
          color: Value(color),
          budgetLimitCents: Value(budget),
          isCustom: const Value(true),
        ));
      } else {
        await db.updateCategory(existing.copyWith(
          name: nameCtrl.text.trim(),
          icon: iconCtrl.text.trim().isEmpty ? '💸' : iconCtrl.text.trim(),
          color: color,
          budgetLimitCents: Value(budget),
        ));
      }
    }
  }
}

class _CategoryTile extends StatelessWidget {
  final Category category;
  final int spent;
  final VoidCallback onTap;
  const _CategoryTile(
      {required this.category, required this.spent, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final limit = category.budgetLimitCents;
    final ratio = (limit != null && limit > 0)
        ? (spent / limit).clamp(0.0, 1.0)
        : null;
    final color = Color(category.color);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.2),
          child: Text(category.icon, style: const TextStyle(fontSize: 18)),
        ),
        title: Text(category.name),
        subtitle: ratio != null
            ? Padding(
                padding: const EdgeInsets.only(top: 6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 5,
                    backgroundColor: AppColors.surface2,
                    valueColor: AlwaysStoppedAnimation(
                        ratio >= 1 ? AppColors.danger : color),
                  ),
                ),
              )
            : null,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(Money.format(spent),
                style: const TextStyle(fontWeight: FontWeight.bold)),
            if (limit != null && limit > 0)
              Text('/ ${Money.format(limit)}',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
