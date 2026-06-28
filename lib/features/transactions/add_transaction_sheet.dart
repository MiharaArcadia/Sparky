import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../state/providers.dart';

/// Bottom sheet to add or edit a transaction (spec 4.3).
class AddTransactionSheet extends ConsumerStatefulWidget {
  final Txn? existing;
  const AddTransactionSheet({super.key, this.existing});

  static Future<void> show(BuildContext context, {Txn? existing}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: AddTransactionSheet(existing: existing),
      ),
    );
  }

  @override
  ConsumerState<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late final TextEditingController _tags;
  String _type = 'expense';
  int? _categoryId;
  int? _accountId;
  DateTime _date = DateTime.now();
  bool _recurring = false;
  String _interval = 'monthly';

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _amount = TextEditingController(
        text: e != null ? (e.amountCents / 100).toStringAsFixed(2) : '');
    _note = TextEditingController(text: e?.note ?? '');
    _tags = TextEditingController(text: e?.tags ?? '');
    _type = e?.type ?? 'expense';
    _categoryId = e?.categoryId;
    _accountId = e?.accountId;
    _date = e?.date ?? DateTime.now();
    _recurring = e?.isRecurring ?? false;
    _interval = e?.recurringInterval ?? 'monthly';
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _tags.dispose();
    super.dispose();
  }

  Color get _typeColor => switch (_type) {
        'income' => AppColors.success,
        'transfer' => AppColors.warning,
        _ => AppColors.danger,
      };

  Future<void> _save() async {
    final cents = Money.parseToCents(_amount.text);
    if (cents <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bitte einen Betrag eingeben.')),
      );
      return;
    }
    final accounts = ref.read(accountsProvider).valueOrNull ?? const [];
    final accountId = _accountId ?? (accounts.isNotEmpty ? accounts.first.id : null);
    if (accountId == null) return;
    final db = ref.read(databaseProvider);

    if (widget.existing != null) {
      await db.updateTransaction(widget.existing!.copyWith(
        amountCents: cents,
        type: _type,
        categoryId: Value(_type == 'income' ? null : _categoryId),
        accountId: accountId,
        date: _date,
        note: Value(_note.text.trim().isEmpty ? null : _note.text.trim()),
        tags: Value(_tags.text.trim().isEmpty ? null : _tags.text.trim()),
        isRecurring: _recurring,
        recurringInterval: Value(_recurring ? _interval : null),
      ));
    } else {
      await db.insertTransaction(TransactionsCompanion.insert(
        accountId: accountId,
        categoryId: Value(_type == 'income' ? null : _categoryId),
        amountCents: cents,
        type: _type,
        date: _date,
        note: Value(_note.text.trim().isEmpty ? null : _note.text.trim()),
        tags: Value(_tags.text.trim().isEmpty ? null : _tags.text.trim()),
        isRecurring: Value(_recurring),
        recurringInterval: Value(_recurring ? _interval : null),
      ));
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const [];
    final accounts = ref.watch(accountsProvider).valueOrNull ?? const [];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.surface2,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(widget.existing == null ? 'Neue Transaktion' : 'Bearbeiten',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: AppSpacing.lg),

              // Amount
              TextField(
                controller: _amount,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                style: TextStyle(
                    fontSize: 34, fontWeight: FontWeight.bold, color: _typeColor),
                decoration: InputDecoration(
                  prefixText: '${Money.currencySymbol} ',
                  prefixStyle: TextStyle(fontSize: 28, color: _typeColor),
                  hintText: '0,00',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Type segmented
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'expense', label: Text('Ausgabe')),
                  ButtonSegment(value: 'income', label: Text('Einnahme')),
                  ButtonSegment(value: 'transfer', label: Text('Transfer')),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
                showSelectedIcon: false,
              ),
              const SizedBox(height: AppSpacing.lg),

              // Category (not for income)
              if (_type != 'income')
                _PickerRow(
                  label: 'Kategorie',
                  child: DropdownButton<int?>(
                    isExpanded: true,
                    value: _categoryId,
                    dropdownColor: AppColors.surface2,
                    hint: const Text('Kategorie wählen'),
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final c in categories)
                        DropdownMenuItem(
                          value: c.id,
                          child: Text('${c.icon}  ${c.name}'),
                        ),
                    ],
                    onChanged: (v) => setState(() => _categoryId = v),
                  ),
                ),

              // Account
              _PickerRow(
                label: 'Konto',
                child: DropdownButton<int?>(
                  isExpanded: true,
                  value: _accountId ?? (accounts.isNotEmpty ? accounts.first.id : null),
                  dropdownColor: AppColors.surface2,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final a in accounts)
                      DropdownMenuItem(value: a.id, child: Text('${a.icon}  ${a.name}')),
                  ],
                  onChanged: (v) => setState(() => _accountId = v),
                ),
              ),

              // Date
              _PickerRow(
                label: 'Datum',
                child: InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2015),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(DateFormat('EEEE, d. MMMM y', 'de').format(_date)),
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _note,
                decoration: const InputDecoration(hintText: 'Notiz (optional)'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _tags,
                decoration: const InputDecoration(hintText: 'Tags (optional, kommagetrennt)'),
              ),
              const SizedBox(height: AppSpacing.sm),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Wiederkehrend'),
                value: _recurring,
                activeThumbColor: AppColors.primary,
                onChanged: (v) => setState(() => _recurring = v),
              ),
              if (_recurring)
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final i in const [
                      ('daily', 'Täglich'),
                      ('weekly', 'Wöchentlich'),
                      ('monthly', 'Monatlich'),
                      ('yearly', 'Jährlich'),
                    ])
                      ChoiceChip(
                        label: Text(i.$2),
                        selected: _interval == i.$1,
                        onSelected: (_) => setState(() => _interval = i.$1),
                      ),
                  ],
                ),

              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _save,
                  child: Text(widget.existing == null ? 'Speichern' : 'Aktualisieren'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  final String label;
  final Widget child;
  const _PickerRow({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: const TextStyle(color: AppColors.textMuted)),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
