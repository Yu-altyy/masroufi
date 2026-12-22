import '../models/financial_transaction.dart';
import '../services/database_service.dart';
import 'transaction_repository.dart';

class SqliteTransactionRepository implements TransactionRepository {
  final DatabaseService service;
  SqliteTransactionRepository(this.service);
  @override
  Future<List<FinancialTransaction>> readAll() async => (await service.db.query(
    'transactions',
    orderBy: 'date DESC, id DESC',
  )).map(FinancialTransaction.fromMap).toList();
  @override
  Future<List<FinancialTransaction>> readMonth(DateTime month) async {
    final start = DateTime(month.year, month.month).toIso8601String();
    final end = DateTime(month.year, month.month + 1).toIso8601String();
    return (await service.db.query(
      'transactions',
      where: 'date >= ? AND date < ?',
      whereArgs: [start, end],
      orderBy: 'date DESC, id DESC',
    )).map(FinancialTransaction.fromMap).toList();
  }

  @override
  Future<int> add(FinancialTransaction transaction) =>
      service.db.insert('transactions', transaction.toMap()..remove('id'));
  @override
  Future<void> update(FinancialTransaction transaction) async {
    if (transaction.id == null) throw ArgumentError('Missing id');
    final rows = await service.db.update(
      'transactions',
      transaction.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
    if (rows != 1) throw StateError('Transaction not found');
  }

  @override
  Future<void> delete(int id) async {
    final rows = await service.db.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows != 1) throw StateError('Transaction not found');
  }
}
