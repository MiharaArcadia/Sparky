import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/money.dart';
import '../data/database.dart';
import 'app_settings.dart';

/// Overridden in main() with the opened database instance.
final databaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('databaseProvider must be overridden in main()');
});

/// Settings controller. Writes through to the Drift settings KV table.
class SettingsController extends StateNotifier<AppSettings> {
  SettingsController(this._db, AppSettings initial) : super(initial) {
    _applyGlobals();
  }

  final AppDatabase _db;

  void _applyGlobals() {
    Money.currencySymbol = state.currencySymbol;
    Money.locale = state.locale == 'en' ? 'en_US' : 'de_DE';
  }

  Future<void> update(AppSettings next) async {
    state = next;
    _applyGlobals();
    final map = next.toMap();
    for (final entry in map.entries) {
      await _db.setSetting(entry.key, entry.value);
    }
  }

  Future<void> patch(AppSettings Function(AppSettings) fn) => update(fn(state));

  /// Loads the full settings map from the DB at startup.
  static Future<AppSettings> load(AppDatabase db) async {
    final rows = await db.select(db.settings).get();
    final map = {for (final r in rows) r.key: r.value};
    return AppSettings.fromMap(map);
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsController, AppSettings>((ref) {
  throw UnimplementedError('settingsProvider must be overridden in main()');
});

/// Currently selected month on the dashboard / statistics (1-based month).
class SelectedMonth {
  final int year;
  final int month;
  const SelectedMonth(this.year, this.month);

  SelectedMonth get previous =>
      month == 1 ? SelectedMonth(year - 1, 12) : SelectedMonth(year, month - 1);
  SelectedMonth get next =>
      month == 12 ? SelectedMonth(year + 1, 1) : SelectedMonth(year, month + 1);

  static SelectedMonth now() {
    final n = DateTime.now();
    return SelectedMonth(n.year, n.month);
  }
}

final selectedMonthProvider =
    StateProvider<SelectedMonth>((ref) => SelectedMonth.now());

// ─────────────────────────── Data streams ───────────────────────────

final categoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(databaseProvider).watchCategories();
});

final accountsProvider = StreamProvider<List<Account>>((ref) {
  return ref.watch(databaseProvider).watchAccounts();
});

final allTransactionsProvider = StreamProvider<List<Txn>>((ref) {
  return ref.watch(databaseProvider).watchTransactions();
});

final monthTransactionsProvider = StreamProvider<List<Txn>>((ref) {
  final m = ref.watch(selectedMonthProvider);
  return ref.watch(databaseProvider).watchTransactionsForMonth(m.year, m.month);
});

final subscriptionsProvider = StreamProvider<List<Subscription>>((ref) {
  return ref.watch(databaseProvider).watchSubscriptions();
});

final savingGoalsProvider = StreamProvider<List<SavingGoal>>((ref) {
  return ref.watch(databaseProvider).watchSavingGoals();
});

/// Aggregated month figures for the dashboard.
class MonthSummary {
  final int incomeCents;
  final int expenseCents;
  final Map<int, int> spendByCategory; // categoryId -> cents (expenses only)
  const MonthSummary(this.incomeCents, this.expenseCents, this.spendByCategory);

  int get balanceCents => incomeCents - expenseCents;
}

final monthSummaryProvider = Provider<MonthSummary>((ref) {
  final txns = ref.watch(monthTransactionsProvider).valueOrNull ?? const <Txn>[];
  int income = 0;
  int expense = 0;
  final byCat = <int, int>{};
  for (final t in txns) {
    if (t.type == 'income') {
      income += t.amountCents;
    } else if (t.type == 'expense') {
      expense += t.amountCents;
      final cid = t.categoryId ?? -1;
      byCat[cid] = (byCat[cid] ?? 0) + t.amountCents;
    }
  }
  return MonthSummary(income, expense, byCat);
});

/// Helper to look up a category by id from the loaded list.
final categoryMapProvider = Provider<Map<int, Category>>((ref) {
  final cats = ref.watch(categoriesProvider).valueOrNull ?? const <Category>[];
  return {for (final c in cats) c.id: c};
});
