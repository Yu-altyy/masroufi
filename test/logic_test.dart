import 'package:flutter_test/flutter_test.dart';
import 'package:masroufi/core/money.dart';
import 'package:masroufi/core/ledger_math.dart';
import 'package:masroufi/models/financial_transaction.dart';
import 'package:masroufi/models/budget.dart';
import 'package:masroufi/models/exchange_rates.dart';

FinancialTransaction transaction(
  String type,
  int amount, {
  int month = 12,
  String category = 'food',
}) => FinancialTransaction.create(
  title: 'test',
  category: category,
  amountMinor: amount,
  date: DateTime(2026, month, 1),
  createdAt: DateTime(2026, 12, 1),
  type: type,
);
void main() {
  test('Iraqi dinar preserves fils through editing and display', () {
    expect(ledgerCurrencies, contains('IQD'));
    expect(parseMinor('١٢٥٠٫١٢٣', currency: 'IQD'), 1250123);
    expect(parseMinor('0.001', currency: 'IQD'), 1);
    expect(parseMinor('1.2345', currency: 'IQD'), isNull);
    expect(minorInput(1250123, currency: 'IQD'), '1250.123');
    expect(
      parseMinor(minorInput(1250123, currency: 'IQD'), currency: 'IQD'),
      1250123,
    );
    expect(money(1250123, 'IQD', 'en'), contains('1,250.123'));
  });
  test('exact integer parsing', () {
    expect(parseMinor('١٢٫٣٤'), 1234);
    expect(parseMinor('0.01'), 1);
    expect(parseMinor('12.3'), 1230);
    expect(parseMinor('0'), isNull);
    expect(parseMinor('-5'), isNull);
    expect(parseMinor('1.234'), isNull);
    expect(parseMinor('NaN'), isNull);
    expect(parseMinor('1e5'), isNull);
  });
  test('income and expense polymorphism', () {
    expect(transaction('income', 100).signedAmount, 100);
    expect(transaction('expense', 100).signedAmount, -100);
  });
  test('monthly and all-time balances', () {
    final all = [
      transaction('income', 10000),
      transaction('expense', 3500),
      transaction('expense', 2000, month: 11),
    ];
    final month = LedgerMath.inMonth(all, DateTime(2026, 12));
    expect(LedgerMath.income(month), 10000);
    expect(LedgerMath.expenses(month), 3500);
    expect(LedgerMath.balance(month), 6500);
    expect(LedgerMath.balance(all), 4500);
    expect(LedgerMath.byCategory(month), {'food': 3500});
  });
  test('empty and negative balance', () {
    expect(LedgerMath.balance([]), 0);
    expect(LedgerMath.balance([transaction('expense', 100)]), -100);
  });
  test('budget overspending', () {
    const b = Budget(year: 2026, month: 12, amountMinor: 10000);
    expect(b.remaining(12000), -2000);
    expect(b.usage(12000), 1.2);
  });
  test('transaction map round-trip', () {
    final t = transaction('income', 123);
    final copy = FinancialTransaction.fromMap(t.toMap());
    expect(copy, isA<IncomeTransaction>());
    expect(copy.amountMinor, 123);
  });
  test('invalid transaction', () {
    expect(() => transaction('expense', 0), throwsArgumentError);
  });
  test('exchange rates JSON and cross conversion', () {
    final rates = ExchangeRates.fromJson({
      'result': 'success',
      'base_code': 'USD',
      'rates': {'USD': 1, 'EUR': 0.8, 'AED': 4},
      'time_last_update_unix': 1000,
      'time_next_update_unix': 2000,
    });
    expect(rates.convert(10, 'EUR', 'AED'), 50);
    expect(rates.convert(1, 'USD', 'USD'), 1);
    expect(() => rates.convert(1, 'XXX', 'USD'), throwsArgumentError);
    expect(() => rates.convert(-1, 'USD', 'EUR'), throwsArgumentError);
  });
  test('invalid API payload', () {
    expect(
      () => ExchangeRates.fromJson({'result': 'error'}),
      throwsFormatException,
    );
  });
  test('budget zero and exact limit', () {
    const zero = Budget(year: 2026, month: 12, amountMinor: 0);
    const limit = Budget(year: 2026, month: 12, amountMinor: 1000);
    expect(zero.usage(100), 0);
    expect(limit.usage(1000), 1);
    expect(limit.remaining(1000), 0);
  });
  test('category totals and percentages exclude income', () {
    final all = [
      transaction('income', 10000),
      transaction('expense', 250),
      transaction('expense', 750, category: 'bills'),
    ];
    final totals = LedgerMath.byCategory(all);
    expect(totals.keys.first, 'bills');
    expect(totals['food']! / LedgerMath.expenses(all) * 100, 25);
  });
}
