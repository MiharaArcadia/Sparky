import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_strings.dart';
import '../../core/constants.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../data/templates.dart';
import '../../state/providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  CommunicationStyle _style = CommunicationStyle.serious;
  final _name = TextEditingController();
  final _income = TextEditingController();
  String _template = 'household';
  final _accountName = TextEditingController(text: 'Girokonto');
  String _accountType = 'bank';
  final _accountBalance = TextEditingController();

  @override
  void dispose() {
    _page.dispose();
    _name.dispose();
    _income.dispose();
    _accountName.dispose();
    _accountBalance.dispose();
    super.dispose();
  }

  void _next() {
    if (_index < 5) {
      _page.nextPage(
          duration: const Duration(milliseconds: 250), curve: Curves.easeInOut);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    final db = ref.read(databaseProvider);

    // Categories from template.
    await CategoryTemplates.apply(db, _template);

    // First account.
    await db.insertAccount(AccountsCompanion.insert(
      name: _accountName.text.trim().isEmpty ? 'Konto' : _accountName.text.trim(),
      type: _accountType,
      balanceCents: Value(Money.parseToCents(_accountBalance.text)),
      icon: Value(switch (_accountType) {
        'cash' => '💵',
        'credit' => '💳',
        'savings' => '🐷',
        _ => '🏦',
      }),
    ));

    // Settings.
    await ref.read(settingsProvider.notifier).update(
          ref.read(settingsProvider).copyWith(
                style: _style,
                userName: _name.text.trim(),
                netIncomeCents: Money.parseToCents(_income.text),
                onboardingDone: true,
              ),
        );
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Progress dots
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  for (var i = 0; i < 6; i++)
                    Expanded(
                      child: Container(
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: i <= _index
                              ? AppColors.primary
                              : AppColors.surface2,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _page,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _index = i),
                children: [
                  _welcome(),
                  _stylePicker(),
                  _profile(),
                  _templatePicker(),
                  _firstAccount(),
                  _done(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _next,
                  child: Text(_index == 5 ? "Los geht's" : 'Weiter'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pad(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: child,
      );

  Widget _welcome() => _pad(Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset('assets/branding/icon-192.png', width: 88, height: 88,
              errorBuilder: (_, _, _) => const Text('⚡', style: TextStyle(fontSize: 64))),
          const SizedBox(height: AppSpacing.xl),
          const Text('Willkommen bei Sparky',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Dein persönliches Haushaltsbuch. Lokal gespeichert, kein Abo, '
            'keine Datenweitergabe. Teil der ArcadiaApps-Familie.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 16, height: 1.5),
          ),
        ],
      ));

  Widget _stylePicker() => _pad(Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Wie soll Sparky mit dir reden?',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.lg),
          for (final s in CommunicationStyle.values)
            Card(
              color: _style == s ? AppColors.primary.withValues(alpha: 0.15) : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
                side: BorderSide(
                    color: _style == s ? AppColors.primary : Colors.transparent),
              ),
              child: ListTile(
                onTap: () => setState(() => _style = s),
                leading: Text(s.emoji, style: const TextStyle(fontSize: 24)),
                title: Text(s.label),
                subtitle: Text(AppStrings(s).greeting(_name.text, DateTime.now()),
                    style: const TextStyle(fontSize: 12)),
              ),
            ),
        ],
      ));

  Widget _profile() => _pad(Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Dein Profil',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.xs),
          const Text('Alles optional — kein Account, keine E-Mail.',
              style: TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: AppSpacing.lg),
          TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Name (optional)')),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _income,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                labelText: 'Netto-Einkommen / Monat (optional)',
                helperText: 'Für den Spar-Coach'),
          ),
        ],
      ));

  Widget _templatePicker() => _pad(Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Welche Kategorien passen zu dir?',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.lg),
          for (final e in CategoryTemplates.all.entries)
            Card(
              color: _template == e.key
                  ? AppColors.primary.withValues(alpha: 0.15)
                  : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
                side: BorderSide(
                    color: _template == e.key
                        ? AppColors.primary
                        : Colors.transparent),
              ),
              child: ListTile(
                onTap: () => setState(() => _template = e.key),
                leading: Text(e.value.emoji, style: const TextStyle(fontSize: 24)),
                title: Text(e.value.title),
                subtitle: Text('${e.value.cats.length} Kategorien',
                    style: const TextStyle(fontSize: 12)),
              ),
            ),
        ],
      ));

  Widget _firstAccount() => _pad(Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Dein erstes Konto',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.lg),
          TextField(
              controller: _accountName,
              decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final t in const [
                ('bank', '🏦 Bank'),
                ('cash', '💵 Bargeld'),
                ('credit', '💳 Kredit'),
                ('savings', '🐷 Sparen'),
              ])
                ChoiceChip(
                  label: Text(t.$2),
                  selected: _accountType == t.$1,
                  onSelected: (_) => setState(() => _accountType = t.$1),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _accountBalance,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Startguthaben (optional)'),
          ),
        ],
      ));

  Widget _done() => _pad(Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text('🎉', style: TextStyle(fontSize: 64)),
          const SizedBox(height: AppSpacing.lg),
          const Text('Fertig!',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          Text(
            AppStrings(_style).greeting(_name.text, DateTime.now()),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 16),
          ),
        ],
      ));
}
