import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3_flutter_libs/sqlite3_flutter_libs.dart';

part 'database.g.dart';

// ─────────────────────────── Tables (spec 3.3) ───────────────────────────
// All amounts are stored as INTEGER cents (spec 6.3).

@DataClassName('Account')
class Accounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get type => text()(); // cash / bank / credit / savings
  IntColumn get balanceCents => integer().withDefault(const Constant(0))();
  IntColumn get color => integer().withDefault(const Constant(0xFFFF6B35))();
  TextColumn get icon => text().withDefault(const Constant('🏦'))();
  TextColumn get currency => text().withDefault(const Constant('EUR'))();
}

@DataClassName('Category')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get icon => text().withDefault(const Constant('💸'))();
  IntColumn get color => integer().withDefault(const Constant(0xFFFF6B35))();
  IntColumn get budgetLimitCents => integer().nullable()();
  TextColumn get templateGroup => text().nullable()();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
  IntColumn get parentId => integer().nullable()();
}

@DataClassName('Txn')
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get accountId => integer()();
  IntColumn get categoryId => integer().nullable()();
  IntColumn get amountCents => integer()();
  TextColumn get type => text()(); // income / expense / transfer
  DateTimeColumn get date => dateTime()();
  TextColumn get note => text().nullable()();
  BoolColumn get isRecurring => boolean().withDefault(const Constant(false))();
  TextColumn get recurringInterval => text().nullable()(); // daily/weekly/monthly/yearly
  TextColumn get tags => text().nullable()();
  IntColumn get transferToAccountId => integer().nullable()();
}

@DataClassName('Budget')
class Budgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer()();
  IntColumn get monthlyLimitCents => integer()();
  BoolColumn get rolloverEnabled => boolean().withDefault(const Constant(false))();
  IntColumn get month => integer()();
  IntColumn get year => integer()();
}

@DataClassName('Subscription')
class Subscriptions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get amountCents => integer()();
  TextColumn get interval => text()(); // weekly / monthly / yearly
  DateTimeColumn get nextDueDate => dateTime()();
  IntColumn get categoryId => integer().nullable()();
  TextColumn get icon => text().withDefault(const Constant('🔁'))();
}

@DataClassName('SavingGoal')
class SavingGoals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get targetAmountCents => integer()();
  IntColumn get currentAmountCents => integer().withDefault(const Constant(0))();
  DateTimeColumn get deadline => dateTime().nullable()();
  TextColumn get icon => text().withDefault(const Constant('🎯'))();
  IntColumn get color => integer().withDefault(const Constant(0xFF4CAF50))();
}

@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

// ─────────────────────────── Database ───────────────────────────

@DriftDatabase(tables: [
  Accounts,
  Categories,
  Transactions,
  Budgets,
  Subscriptions,
  SavingGoals,
  Settings,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  // ── Settings KV ──
  Future<String?> getSetting(String key) async {
    final row = await (select(settings)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) =>
      into(settings).insertOnConflictUpdate(SettingRow(key: key, value: value));

  // ── Accounts ──
  Future<List<Account>> getAccounts() => select(accounts).get();
  Stream<List<Account>> watchAccounts() => select(accounts).watch();
  Future<int> insertAccount(AccountsCompanion a) => into(accounts).insert(a);
  Future<bool> updateAccount(Account a) => update(accounts).replace(a);
  Future<int> deleteAccount(int id) =>
      (delete(accounts)..where((t) => t.id.equals(id))).go();

  // ── Categories ──
  Future<List<Category>> getCategories() => select(categories).get();
  Stream<List<Category>> watchCategories() => select(categories).watch();
  Future<int> insertCategory(CategoriesCompanion c) => into(categories).insert(c);
  Future<bool> updateCategory(Category c) => update(categories).replace(c);
  Future<int> deleteCategory(int id) =>
      (delete(categories)..where((t) => t.id.equals(id))).go();

  // ── Transactions ──
  Stream<List<Txn>> watchTransactions() =>
      (select(transactions)..orderBy([(t) => OrderingTerm.desc(t.date)])).watch();

  Future<List<Txn>> transactionsForMonth(int year, int month) {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 1);
    return (select(transactions)
          ..where((t) => t.date.isBiggerOrEqualValue(start) &
              t.date.isSmallerThanValue(end))
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .get();
  }

  Stream<List<Txn>> watchTransactionsForMonth(int year, int month) {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 1);
    return (select(transactions)
          ..where((t) => t.date.isBiggerOrEqualValue(start) &
              t.date.isSmallerThanValue(end))
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .watch();
  }

  Future<int> insertTransaction(TransactionsCompanion t) =>
      into(transactions).insert(t);
  Future<bool> updateTransaction(Txn t) => update(transactions).replace(t);
  Future<int> deleteTransaction(int id) =>
      (delete(transactions)..where((t) => t.id.equals(id))).go();

  // ── Budgets ──
  Future<List<Budget>> budgetsForMonth(int year, int month) =>
      (select(budgets)..where((b) => b.year.equals(year) & b.month.equals(month)))
          .get();
  Future<int> upsertBudget(BudgetsCompanion b) =>
      into(budgets).insertOnConflictUpdate(b);

  // ── Subscriptions ──
  Stream<List<Subscription>> watchSubscriptions() =>
      (select(subscriptions)..orderBy([(s) => OrderingTerm.asc(s.nextDueDate)]))
          .watch();
  Future<List<Subscription>> getSubscriptions() => select(subscriptions).get();
  Future<int> insertSubscription(SubscriptionsCompanion s) =>
      into(subscriptions).insert(s);
  Future<bool> updateSubscription(Subscription s) =>
      update(subscriptions).replace(s);
  Future<int> deleteSubscription(int id) =>
      (delete(subscriptions)..where((t) => t.id.equals(id))).go();

  // ── Saving goals ──
  Stream<List<SavingGoal>> watchSavingGoals() => select(savingGoals).watch();
  Future<int> insertSavingGoal(SavingGoalsCompanion g) =>
      into(savingGoals).insert(g);
  Future<bool> updateSavingGoal(SavingGoal g) => update(savingGoals).replace(g);
  Future<int> deleteSavingGoal(int id) =>
      (delete(savingGoals)..where((t) => t.id.equals(id))).go();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationSupportDirectory();
    final file = File(p.join(dir.path, 'sparky.sqlite'));
    if (Platform.isAndroid) {
      await applyWorkaroundToOpenSqlite3OnOldAndroidVersions();
    }
    return NativeDatabase.createInBackground(file);
  });
}
