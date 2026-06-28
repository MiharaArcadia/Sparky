// Rule-based savings coach (spec 4.7). All calculations are local and
// deterministic — no AI, no API, no network. Reference percentages are a
// fixed embedded table.

class Guideline {
  final String category; // matched loosely against category names
  final int percent;
  const Guideline(this.category, this.percent);
}

/// Reference guideline table by net monthly income bracket (spec 4.7).
class SavingsGuidelines {
  SavingsGuidelines._();

  static List<Guideline> forIncome(int netIncomeCents) {
    final net = netIncomeCents / 100.0;
    if (net < 2000) {
      return const [
        Guideline('Wohnen', 35),
        Guideline('Lebensmittel', 18),
        Guideline('Transport', 12),
        Guideline('Freizeit', 10),
        Guideline('Sparen', 10),
      ];
    } else if (net <= 3500) {
      return const [
        Guideline('Wohnen', 30),
        Guideline('Lebensmittel', 15),
        Guideline('Transport', 10),
        Guideline('Freizeit', 15),
        Guideline('Sparen', 15),
      ];
    }
    return const [
      Guideline('Wohnen', 25),
      Guideline('Lebensmittel', 12),
      Guideline('Transport', 8),
      Guideline('Freizeit', 20),
      Guideline('Sparen', 20),
    ];
  }
}

class CoachFinding {
  final String category;
  final int realPercent;
  final int targetPercent;
  final int potentialSaveCents; // monthly saving potential if overspending
  const CoachFinding({
    required this.category,
    required this.realPercent,
    required this.targetPercent,
    required this.potentialSaveCents,
  });

  bool get isOver => realPercent > targetPercent;
}

class SavingsAnalysis {
  final List<CoachFinding> findings;
  final int totalExpenseCents;
  const SavingsAnalysis(this.findings, this.totalExpenseCents);
}

/// Compares real spend per category against the guideline for the user's
/// income and returns concrete findings sorted by saving potential.
SavingsAnalysis analyzeSpending({
  required int netIncomeCents,
  required Map<String, int> spendByCategoryName, // name -> cents this month
}) {
  final total = spendByCategoryName.values.fold<int>(0, (a, b) => a + b);
  if (total == 0 || netIncomeCents <= 0) {
    return SavingsAnalysis(const [], total);
  }
  final guidelines = SavingsGuidelines.forIncome(netIncomeCents);
  final findings = <CoachFinding>[];

  for (final g in guidelines) {
    // Match category names loosely (case-insensitive contains).
    final spend = spendByCategoryName.entries
        .where((e) => e.key.toLowerCase().contains(g.category.toLowerCase()))
        .fold<int>(0, (a, e) => a + e.value);
    final realPercent = ((spend / netIncomeCents) * 100).round();
    final targetCents = (netIncomeCents * g.percent / 100).round();
    final overCents = spend - targetCents;
    findings.add(CoachFinding(
      category: g.category,
      realPercent: realPercent,
      targetPercent: g.percent,
      potentialSaveCents: overCents > 0 ? overCents : 0,
    ));
  }

  findings.sort((a, b) => b.potentialSaveCents.compareTo(a.potentialSaveCents));
  return SavingsAnalysis(findings, total);
}

/// Emergency fund target = N net monthly incomes (spec 4.7).
int emergencyFundTargetCents(int netIncomeCents, {int months = 3}) =>
    netIncomeCents * months;
