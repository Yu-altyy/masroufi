import '../models/financial_transaction.dart';

class LedgerMath {
  static List<FinancialTransaction> inMonth(
    Iterable<FinancialTransaction> all,
    DateTime month,
  ) => all
      .where((t) => t.date.year == month.year && t.date.month == month.month)
      .toList();
  static int income(Iterable<FinancialTransaction> all) => all
      .where((t) => t.type == 'income')
      .fold(0, (sum, t) => sum + t.amountMinor);
  static int expenses(Iterable<FinancialTransaction> all) => all
      .where((t) => t.type == 'expense')
      .fold(0, (sum, t) => sum + t.amountMinor);
  static int balance(Iterable<FinancialTransaction> all) =>
      all.fold(0, (sum, t) => sum + t.signedAmount);
  static Map<String, int> byCategory(Iterable<FinancialTransaction> all) {
    final result = <String, int>{};
    for (final t in all.where((t) => t.type == 'expense')) {
      result.update(
        t.category,
        (v) => v + t.amountMinor,
        ifAbsent: () => t.amountMinor,
      );
    }
    return Map.fromEntries(
      result.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
    );
  }
}
