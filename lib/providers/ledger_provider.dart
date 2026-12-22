import 'package:flutter/foundation.dart';
import '../models/financial_transaction.dart';
import '../models/budget.dart';
import '../repositories/transaction_repository.dart';
import '../services/database_service.dart';
import '../core/ledger_math.dart';

class LedgerProvider extends ChangeNotifier {
  final TransactionRepository repository;
  final DatabaseService database;
  LedgerProvider(this.repository, this.database);
  List<FinancialTransaction> _transactions = [];
  List<Budget> _budgets = [];
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  bool _busy = false;
  bool get busy => _busy;
  DateTime get month => _month;
  List<FinancialTransaction> get all => List.unmodifiable(_transactions);
  List<FinancialTransaction> get monthly =>
      LedgerMath.inMonth(_transactions, _month);
  int get income => LedgerMath.income(monthly);
  int get expenses => LedgerMath.expenses(monthly);
  int get balance => LedgerMath.balance(_transactions);
  int get net => LedgerMath.balance(monthly);
  Map<String, int> get categories => LedgerMath.byCategory(monthly);
  bool get currencyLocked => _transactions.isNotEmpty || _budgets.isNotEmpty;
  Budget? get budget {
    for (final b in _budgets) {
      if (b.year == month.year && b.month == month.month) return b;
    }
    return null;
  }

  Future<void> initialize() async {
    _transactions = await repository.readAll();
    _budgets = await database.budgets();
    notifyListeners();
  }

  void changeMonth(int delta) {
    if (_busy) return;
    final next = DateTime(_month.year, _month.month + delta);
    if (next.isBefore(DateTime(2000)) || next.isAfter(DateTime(2100, 12))) {
      return;
    }
    _month = next;
    notifyListeners();
  }

  Future<void> _mutate(Future<void> Function() action) async {
    if (_busy) throw StateError('Operation in progress');
    _busy = true;
    notifyListeners();
    try {
      await action();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> save(FinancialTransaction t) => _mutate(() async {
    if (t.id == null) {
      final id = await repository.add(t);
      _transactions.add(FinancialTransaction.fromMap({...t.toMap(), 'id': id}));
    } else {
      await repository.update(t);
      _transactions = _transactions
          .map((old) => old.id == t.id ? t : old)
          .toList();
    }
    _transactions.sort((a, b) {
      final date = b.date.compareTo(a.date);
      return date == 0 ? b.id!.compareTo(a.id!) : date;
    });
  });
  Future<void> delete(int id) => _mutate(() async {
    await repository.delete(id);
    _transactions.removeWhere((t) => t.id == id);
  });
  Future<void> saveBudget(int value) => _mutate(() async {
    final b = Budget(year: month.year, month: month.month, amountMinor: value);
    await database.saveBudget(b);
    _budgets.removeWhere((old) => old.year == b.year && old.month == b.month);
    _budgets.add(b);
  });

  Future<void> resetBudget({DateTime? forMonth}) => _mutate(() async {
    final target = forMonth ?? month;
    await database.deleteBudget(year: target.year, month: target.month);
    _budgets.removeWhere(
      (budget) => budget.year == target.year && budget.month == target.month,
    );
  });
}
