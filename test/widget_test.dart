import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:masroufi/models/financial_transaction.dart';
import 'package:masroufi/providers/ledger_provider.dart';
import 'package:masroufi/providers/settings_provider.dart';
import 'package:masroufi/repositories/sqlite_transaction_repository.dart';
import 'package:masroufi/services/database_service.dart';
import 'package:masroufi/screens/transaction_form.dart';
import 'package:masroufi/screens/dashboard_screen.dart';
import 'package:masroufi/screens/budget_screen.dart';
import 'package:masroufi/screens/transactions_screen.dart';
import 'package:masroufi/screens/statistics_screen.dart';
import 'package:masroufi/screens/main_screen.dart';
import 'package:masroufi/screens/settings_screen.dart';
import 'package:masroufi/core/ui.dart';
import 'package:masroufi/widgets/common.dart';

Future<void> withLedger(
  WidgetTester tester,
  Widget screen,
  Future<void> Function(LedgerProvider ledger) check, {
  bool seed = false,
  Locale locale = const Locale('en'),
  String currency = 'USD',
  Brightness brightness = Brightness.light,
}) async {
  final db = (await tester.runAsync(
    () => databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: DatabaseService.createSchema,
      ),
    ),
  ))!;
  final service = DatabaseService(db);
  final ledger = LedgerProvider(SqliteTransactionRepository(service), service);
  final settings = SettingsProvider(service);
  try {
    if (currency != 'USD') {
      await tester.runAsync(() => settings.setCurrency(currency));
    }
    if (seed) {
      await tester.runAsync(
        () => ledger.save(
          FinancialTransaction.create(
            title: 'Groceries',
            category: 'food',
            amountMinor: 2500,
            date: DateTime.now(),
            createdAt: DateTime.now(),
            type: 'expense',
          ),
        ),
      );
    }
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: ledger),
          ChangeNotifierProvider.value(value: settings),
        ],
        child: MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('ar'), Locale('en')],
          locale: locale,
          theme: appTheme(brightness),
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await check(ledger);
  } finally {
    await tester.pumpWidget(const SizedBox());
    ledger.dispose();
    settings.dispose();
    await tester.runAsync(() => db.close());
  }
}

void main() {
  sqfliteFfiInit();
  for (final language in ['ar', 'en']) {
    testWidgets('settings budget reset confirms and translates in $language', (
      tester,
    ) async {
      final arabic = language == 'ar';
      final label = arabic ? 'تصفير الميزانية' : 'Reset budget';
      await withLedger(
        tester,
        const Scaffold(body: SettingsScreen()),
        (ledger) async {
          await tester.runAsync(() => ledger.saveBudget(2000));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text(label));
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          await tester.tap(find.text(arabic ? 'إلغاء' : 'Cancel'));
          await tester.pumpAndSettle();
          expect(ledger.budget?.amountMinor, 2000);
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          await tester.tap(find.text(arabic ? 'تصفير' : 'Reset'));
          await tester.pump();
          final deadline = DateTime.now().add(const Duration(seconds: 10));
          while (ledger.budget != null && DateTime.now().isBefore(deadline)) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump();
          }
          await tester.pumpAndSettle();
          expect(ledger.budget, isNull);
          expect(ledger.all.single.title, 'Groceries');
          expect(
            tester
                .widget<OutlinedButton>(
                  find.widgetWithText(OutlinedButton, label),
                )
                .onPressed,
            isNull,
          );
          expect(
            find.text(arabic ? 'تم تصفير الميزانية' : 'Budget reset'),
            findsOneWidget,
          );
        },
        seed: true,
        locale: Locale(language),
      );
    });
  }
  for (final brightness in Brightness.values) {
    testWidgets('Iraqi header and navigation fit in $brightness', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await withLedger(
        tester,
        const MainScreen(),
        (_) async {
          expect(find.text('IQD'), findsOneWidget);
          await tester.tap(find.byTooltip('عملة السجل المالي'));
          await tester.pumpAndSettle();
          expect(find.text('التفضيلات'), findsOneWidget);
          await tester.tap(find.bySemanticsLabel('العمليات'));
          await tester.pumpAndSettle();
          expect(find.byTooltip('فلترة العمليات'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
        locale: const Locale('ar'),
        currency: 'IQD',
        brightness: brightness,
      );
    });
  }
  testWidgets('filters apply on confirmation and can be removed', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await withLedger(tester, const Scaffold(body: TransactionsScreen()), (
      _,
    ) async {
      expect(find.text('Groceries'), findsOneWidget);
      await tester.tap(find.byTooltip('Filter transactions'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Income'));
      await tester.tap(find.text('Apply filters'));
      await tester.pumpAndSettle();
      expect(find.text('Groceries'), findsNothing);
      expect(find.text('No results'), findsOneWidget);
      await tester.tap(find.byTooltip('Filter transactions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      Navigator.of(tester.element(find.text('Apply filters'))).pop();
      await tester.pumpAndSettle();
      expect(find.text('No results'), findsOneWidget);
      final chip = tester.widget<InputChip>(find.byType(InputChip));
      chip.onDeleted!();
      await tester.pumpAndSettle();
      expect(find.text('Groceries'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, seed: true);
  });
  testWidgets('Arabic statistics fit a narrow screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await withLedger(
      tester,
      const StatisticsScreen(),
      (_) async {
        await tester.pumpAndSettle();
        expect(find.text('إجمالي المصاريف'), findsOneWidget);
        expect(find.text('100.0%'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
      seed: true,
      locale: const Locale('ar'),
    );
  });
  testWidgets('transaction form rejects empty title and amount', (
    tester,
  ) async {
    await withLedger(tester, const TransactionForm(), (_) async {
      await tester.ensureVisible(find.text('Save transaction'));
      await tester.tap(find.text('Save transaction'));
      await tester.pumpAndSettle();
      expect(find.text('Title is required'), findsOneWidget);
      expect(
        find.text('Enter a positive amount, up to 2 decimals'),
        findsOneWidget,
      );
      expect(find.text('Choose a category'), findsOneWidget);
    });
  });
  testWidgets('dashboard displays a meaningful empty state', (tester) async {
    await withLedger(tester, Scaffold(body: DashboardScreen(onAll: () {})), (
      _,
    ) async {
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No transactions'), findsOneWidget);
    });
  });
  testWidgets('dashboard shows actual recorded data', (tester) async {
    await withLedger(tester, Scaffold(body: DashboardScreen(onAll: () {})), (
      ledger,
    ) async {
      expect(ledger.expenses, 2500);
      expect(ledger.balance, -2500);
      expect(find.text('Groceries'), findsOneWidget);
      expect(find.byType(EmptyState), findsNothing);
    }, seed: true);
  });
  testWidgets('switching budget month discards unsaved input', (tester) async {
    await withLedger(tester, const BudgetScreen(), (ledger) async {
      final field = find.byType(TextFormField);
      await tester.enterText(field, '500');
      expect(find.text('500'), findsOneWidget);
      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextFormField>(field).controller!.text, isEmpty);
    });
  });
}
