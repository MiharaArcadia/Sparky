import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_strings.dart';
import '../../core/constants.dart';
import '../../core/money.dart';
import '../../state/providers.dart';
import '../categories/categories_screen.dart';
import '../export/export_service.dart';
import '../subscriptions/subscriptions_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Einstellungen')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _section('Persönlich'),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Name'),
            subtitle: Text(settings.userName.isEmpty ? '—' : settings.userName),
            onTap: () => _editText(
              context,
              'Dein Name',
              settings.userName,
              (v) => controller.patch((s) => s.copyWith(userName: v)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: const Text('Netto-Einkommen (für Spar-Coach)'),
            subtitle: Text(settings.netIncomeCents > 0
                ? '${Money.format(settings.netIncomeCents)} / Monat'
                : '—'),
            onTap: () => _editText(
              context,
              'Netto-Einkommen pro Monat',
              settings.netIncomeCents > 0
                  ? (settings.netIncomeCents / 100).toStringAsFixed(2)
                  : '',
              (v) => controller.patch(
                  (s) => s.copyWith(netIncomeCents: Money.parseToCents(v))),
              number: true,
            ),
          ),

          _section('Kommunikationsstil'),
          RadioGroup<CommunicationStyle>(
            groupValue: settings.style,
            onChanged: (v) =>
                controller.patch((s) => s.copyWith(style: v ?? s.style)),
            child: Column(
              children: [
                for (final style in CommunicationStyle.values)
                  RadioListTile<CommunicationStyle>(
                    value: style,
                    activeColor: AppColors.primary,
                    title: Text('${style.emoji}  ${style.label}'),
                    subtitle: Text(
                      AppStrings(style).budgetWarning('Freizeit', 85),
                      maxLines: 2,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textMuted),
                    ),
                  ),
              ],
            ),
          ),

          _section('Region'),
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text('Sprache'),
            trailing: DropdownButton<String>(
              value: settings.locale,
              dropdownColor: AppColors.surface2,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(value: 'de', child: Text('Deutsch')),
                DropdownMenuItem(value: 'en', child: Text('English')),
              ],
              onChanged: (v) =>
                  controller.patch((s) => s.copyWith(locale: v ?? 'de')),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.euro),
            title: const Text('Währung'),
            trailing: DropdownButton<String>(
              value: settings.currencySymbol,
              dropdownColor: AppColors.surface2,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(value: '€', child: Text('€  EUR')),
                DropdownMenuItem(value: 'CHF', child: Text('CHF')),
                DropdownMenuItem(value: r'$', child: Text(r'$  USD')),
                DropdownMenuItem(value: '£', child: Text('£  GBP')),
              ],
              onChanged: (v) => controller.patch((s) => s.copyWith(
                    currencySymbol: v ?? '€',
                    currency: switch (v) {
                      'CHF' => 'CHF',
                      r'$' => 'USD',
                      '£' => 'GBP',
                      _ => 'EUR',
                    },
                  )),
            ),
          ),

          _section('Verwaltung'),
          ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('Kategorien'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const CategoriesScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.autorenew),
            title: const Text('Abos'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const SubscriptionsScreen())),
          ),

          _section('Daten'),
          ListTile(
            leading: const Icon(Icons.table_chart_outlined),
            title: const Text('CSV exportieren'),
            onTap: () async {
              final svc = ExportService(ref.read(databaseProvider));
              final file = await svc.exportCsv();
              await svc.share(file, text: 'Sparky CSV-Export');
            },
          ),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: const Text('PDF-Monatsauswertung'),
            onTap: () async {
              final m = ref.read(selectedMonthProvider);
              final svc = ExportService(ref.read(databaseProvider));
              final file = await svc.exportMonthPdf(m.year, m.month);
              await svc.share(file, text: 'Sparky PDF-Auswertung');
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined, color: AppColors.danger),
            title: const Text('App zurücksetzen',
                style: TextStyle(color: AppColors.danger)),
            onTap: () => _confirmReset(context, ref),
          ),

          _section('Über'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Version'),
            trailing: Text('1.0.0'),
          ),
          const ListTile(
            leading: Icon(Icons.shield_outlined),
            title: Text('Datenschutz'),
            subtitle: Text('100 % lokal · keine Cloud · kein Tracking'),
          ),
          const ListTile(
            leading: Icon(Icons.alternate_email),
            title: Text('Kontakt'),
            subtitle: Text('ArcadiaApps@proton.me'),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(0, AppSpacing.lg, 0, AppSpacing.sm),
        child: Text(title.toUpperCase(),
            style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8)),
      );

  Future<void> _editText(BuildContext context, String title, String initial,
      void Function(String) onSave,
      {bool number = false}) async {
    final ctrl = TextEditingController(text: initial);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: number ? TextInputType.number : TextInputType.text,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Abbrechen')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Speichern')),
        ],
      ),
    );
    if (ok == true) onSave(ctrl.text.trim());
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Wirklich zurücksetzen?'),
        content: const Text(
            'Alle Konten, Kategorien, Transaktionen und Einstellungen werden '
            'unwiderruflich gelöscht.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Abbrechen')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final db = ref.read(databaseProvider);
      await db.transaction(() async {
        await db.delete(db.transactions).go();
        await db.delete(db.categories).go();
        await db.delete(db.accounts).go();
        await db.delete(db.budgets).go();
        await db.delete(db.subscriptions).go();
        await db.delete(db.savingGoals).go();
        await db.delete(db.settings).go();
      });
      if (context.mounted) {
        // Force back to onboarding by clearing the flag.
        await ref
            .read(settingsProvider.notifier)
            .update(ref.read(settingsProvider).copyWith(onboardingDone: false));
      }
    }
  }
}
