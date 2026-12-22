import '../models/financial_transaction.dart';

abstract class TransactionRepository {
  Future<List<FinancialTransaction>> readAll();
  Future<List<FinancialTransaction>> readMonth(DateTime month);
  Future<int> add(FinancialTransaction transaction);
  Future<void> update(FinancialTransaction transaction);
  Future<void> delete(int id);
}
