import 'package:drift/drift.dart';

import 'database.dart';

DateTime _advance(DateTime from, String interval) {
  switch (interval) {
    case 'daily':
      return from.add(const Duration(days: 1));
    case 'weekly':
      return from.add(const Duration(days: 7));
    case 'yearly':
      return DateTime(from.year + 1, from.month, from.day);
    case 'monthly':
    default:
      return DateTime(from.year, from.month + 1, from.day);
  }
}

/// Processes due subscriptions: books a transaction for each subscription
/// whose nextDueDate has passed, and advances the due date (spec 4.6).
/// Runs once on app start. No network involved.
Future<int> processDueSubscriptions(AppDatabase db, {DateTime? now}) async {
  final today = now ?? DateTime.now();
  final subs = await db.getSubscriptions();
  final accounts = await db.getAccounts();
  if (accounts.isEmpty) return 0;
  final defaultAccount = accounts.first.id;
  var booked = 0;

  for (final s in subs) {
    var due = s.nextDueDate;
    // Catch up on every missed cycle.
    while (!due.isAfter(today)) {
      await db.insertTransaction(TransactionsCompanion.insert(
        accountId: defaultAccount,
        categoryId: Value(s.categoryId),
        amountCents: s.amountCents,
        type: 'expense',
        date: due,
        note: Value('${s.name} (Abo)'),
        isRecurring: const Value(true),
        recurringInterval: Value(s.interval),
      ));
      booked++;
      due = _advance(due, s.interval);
    }
    if (due != s.nextDueDate) {
      await db.updateSubscription(s.copyWith(nextDueDate: due));
    }
  }
  return booked;
}
