import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/budget.dart';

class DatabaseService {
  final Database db;
  DatabaseService(this.db);
  static Future<DatabaseService> open() async => DatabaseService(
    await openDatabase(
      p.join(await getDatabasesPath(), 'masroufi.db'),
      version: 1,
      onCreate: createSchema,
    ),
  );
  static Future<void> createSchema(Database db, int version) async {
    await db.execute(
      '''CREATE TABLE transactions (
      id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL,
      amount_minor INTEGER NOT NULL CHECK(amount_minor > 0),
      type TEXT NOT NULL CHECK(type IN ('income','expense')),
      category TEXT NOT NULL, date TEXT NOT NULL, notes TEXT, created_at TEXT NOT NULL)''',
    );
    await db.execute('CREATE INDEX transaction_date_idx ON transactions(date)');
    await db.execute(
      '''CREATE TABLE budgets (id INTEGER PRIMARY KEY AUTOINCREMENT,
      month INTEGER NOT NULL CHECK(month BETWEEN 1 AND 12), year INTEGER NOT NULL,
      amount_minor INTEGER NOT NULL CHECK(amount_minor > 0), UNIQUE(year,month))''',
    );
    await db.execute(
      'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE exchange_rates_cache (id INTEGER PRIMARY KEY CHECK(id = 1), payload TEXT NOT NULL)',
    );
  }

  Future<List<Budget>> budgets() async =>
      (await db.query('budgets')).map(Budget.fromMap).toList();
  Future<void> saveBudget(Budget budget) async {
    await db.insert(
      'budgets',
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteBudget({required int year, required int month}) async {
    await db.delete(
      'budgets',
      where: 'year = ? AND month = ?',
      whereArgs: [year, month],
    );
  }

  Future<Map<String, String>> settings() async => {
    for (final row in await db.query('settings'))
      row['key'] as String: row['value'] as String,
  };
  Future<void> setSetting(String key, String value) async {
    await db.insert('settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> setLedgerCurrency(String currency) async {
    // The database itself enforces the currency lock, not just the UI.
    await db.transaction((txn) async {
      final count =
          Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT (SELECT COUNT(*) FROM transactions) + (SELECT COUNT(*) FROM budgets)',
            ),
          ) ??
          0;
      if (count != 0) throw StateError('Ledger currency is locked');
      await txn.insert('settings', {
        'key': 'currency',
        'value': currency,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  Future<String?> readCache() async {
    final rows = await db.query(
      'exchange_rates_cache',
      where: 'id = ?',
      whereArgs: [1],
    );
    return rows.isEmpty ? null : rows.first['payload'] as String;
  }

  Future<void> writeCache(String payload) async {
    await db.insert('exchange_rates_cache', {
      'id': 1,
      'payload': payload,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
