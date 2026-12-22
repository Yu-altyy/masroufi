import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:masroufi/models/budget.dart';
import 'package:masroufi/models/financial_transaction.dart';
import 'package:masroufi/services/database_service.dart';
import 'package:masroufi/repositories/sqlite_transaction_repository.dart';
import 'package:masroufi/providers/settings_provider.dart';
import 'package:masroufi/providers/ledger_provider.dart';

void main() {
  sqfliteFfiInit();
  late Database db;
  late DatabaseService service;
  late SqliteTransactionRepository repository;
  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: DatabaseService.createSchema,
      ),
    );
    service = DatabaseService(db);
    repository = SqliteTransactionRepository(service);
  });
  tearDown(() async => db.close());
  test(
    'reset targets one month and preserves transactions and currency lock',
    () async {
      final ledger = LedgerProvider(repository, service);
      final month = ledger.month;
      final next = DateTime(month.year, month.month + 1);
      final id = await repository.add(
        FinancialTransaction.create(
          title: 'Food',
          category: 'food',
          amountMinor: 1500,
          type: 'expense',
          date: month,
          createdAt: month,
        ),
      );
      await service.saveBudget(
        Budget(year: next.year, month: next.month, amountMinor: 3000),
      );
      await ledger.initialize();
      await ledger.saveBudget(2000);
      ledger.changeMonth(1);
      await ledger.resetBudget(forMonth: month);
      expect(ledger.budget?.amountMinor, 3000);
      ledger.changeMonth(-1);
      expect(ledger.budget, isNull);
      expect((await service.budgets()).single.amountMinor, 3000);
      expect((await repository.readAll()).single.id, id);
      expect(ledger.currencyLocked, isTrue);
      ledger.changeMonth(1);
      await ledger.resetBudget();
      expect(await service.budgets(), isEmpty);
      expect(ledger.currencyLocked, isTrue);
      await expectLater(service.setLedgerCurrency('IQD'), throwsStateError);
      await ledger.delete(id);
      expect(ledger.currencyLocked, isFalse);
      await service.setLedgerCurrency('IQD');
      ledger.dispose();
    },
  );
  test(
    'records and settings survive closing and reopening the database',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'masroufi-storage-',
      );
      final file = '${directory.path}${Platform.pathSeparator}ledger.db';
      Database? stored;
      try {
        stored = await databaseFactoryFfi.openDatabase(
          file,
          options: OpenDatabaseOptions(
            version: 1,
            onCreate: DatabaseService.createSchema,
          ),
        );
        final first = DatabaseService(stored);
        await first.setLedgerCurrency('IQD');
        await first.setSetting('language', 'en');
        await SqliteTransactionRepository(first).add(
          FinancialTransaction.create(
            title: 'Household shopping',
            category: 'shopping',
            amountMinor: 12500123,
            type: 'expense',
            date: DateTime(2026, 12, 1),
            createdAt: DateTime(2026, 12, 1),
          ),
        );
        await first.saveBudget(
          const Budget(year: 2026, month: 12, amountMinor: 50000000),
        );
        await first.writeCache('saved payload');
        await stored.close();
        stored = await databaseFactoryFfi.openDatabase(file);
        final reopened = DatabaseService(stored);
        expect(
          (await SqliteTransactionRepository(
            reopened,
          ).readAll()).single.amountMinor,
          12500123,
        );
        expect((await reopened.budgets()).single.amountMinor, 50000000);
        expect((await reopened.settings())['currency'], 'IQD');
        expect((await reopened.settings())['language'], 'en');
        expect(await reopened.readCache(), 'saved payload');
        await expectLater(reopened.setLedgerCurrency('USD'), throwsStateError);
      } finally {
        await stored?.close();
        await databaseFactoryFfi.deleteDatabase(file);
        await directory.delete();
      }
    },
  );
  FinancialTransaction make({int? id, int amount = 100, int month = 12}) =>
      FinancialTransaction.create(
        id: id,
        title: 'Food',
        category: 'food',
        amountMinor: amount,
        type: 'expense',
        date: DateTime(2026, month, 1),
        createdAt: DateTime(2026, 12, 1),
      );
  test('CRUD and date filter', () async {
    final id = await repository.add(make());
    await repository.add(make(month: 11));
    expect((await repository.readAll()).length, 2);
    expect((await repository.readMonth(DateTime(2026, 12))).single.id, id);
    await repository.update(make(id: id, amount: 250));
    expect(
      (await repository.readMonth(DateTime(2026, 12))).single.amountMinor,
      250,
    );
    await repository.delete(id);
    expect((await repository.readAll()).length, 1);
  });
  test('budget uniqueness and independent months', () async {
    await service.saveBudget(
      const Budget(year: 2026, month: 12, amountMinor: 1000),
    );
    await service.saveBudget(
      const Budget(year: 2026, month: 12, amountMinor: 2000),
    );
    await service.saveBudget(
      const Budget(year: 2026, month: 11, amountMinor: 3000),
    );
    final budgets = await service.budgets();
    expect(budgets.length, 2);
    expect(budgets.firstWhere((b) => b.month == 12).amountMinor, 2000);
  });
  test('ledger currency lock', () async {
    await service.setLedgerCurrency('SYP');
    expect((await service.settings())['currency'], 'SYP');
    await repository.add(make());
    await expectLater(
      service.setLedgerCurrency('EUR'),
      throwsA(isA<StateError>()),
    );
  });
  test('cache storage', () async {
    expect(await service.readCache(), isNull);
    await service.writeCache('test');
    expect(await service.readCache(), 'test');
  });
  test(
    'Iraqi currency and fils persist without changing existing units',
    () async {
      final settings = SettingsProvider(service);
      await settings.setCurrency('IQD');
      await repository.add(make(amount: 1250123));
      final restored = SettingsProvider(service);
      await restored.initialize();
      expect(restored.currency, 'IQD');
      expect((await repository.readAll()).single.amountMinor, 1250123);
      await expectLater(restored.setCurrency('USD'), throwsStateError);
      settings.dispose();
      restored.dispose();
    },
  );
  test('budget alone locks the ledger currency', () async {
    await service.saveBudget(
      const Budget(year: 2026, month: 12, amountMinor: 2000),
    );
    await expectLater(service.setLedgerCurrency('EUR'), throwsStateError);
  });
}
