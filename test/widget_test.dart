// Basic unit tests for Sparky core logic.
import 'package:flutter_test/flutter_test.dart';
import 'package:sparky/core/app_strings.dart';
import 'package:sparky/core/money.dart';
import 'package:sparky/features/savings/savings_engine.dart';

void main() {
  test('Money parses and formats cents without rounding errors', () {
    expect(Money.parseToCents('12,50'), 1250);
    expect(Money.parseToCents('12.50'), 1250);
    expect(Money.parseToCents('1.000,00'), 100000);
    expect(Money.parseToCents(''), 0);
  });

  test('AppStrings returns a distinct message per communication style', () {
    final msgs = CommunicationStyle.values
        .map((s) => AppStrings(s).budgetExceeded('Freizeit', 2340))
        .toSet();
    expect(msgs.length, CommunicationStyle.values.length);
  });

  test('Savings engine flags overspending against guidelines', () {
    final analysis = analyzeSpending(
      netIncomeCents: 200000, // 2000 €
      spendByCategoryName: {'Freizeit': 56000}, // 28% vs 10% target
    );
    final freizeit = analysis.findings.firstWhere((f) => f.category == 'Freizeit');
    expect(freizeit.isOver, true);
    expect(freizeit.potentialSaveCents, greaterThan(0));
  });
}
