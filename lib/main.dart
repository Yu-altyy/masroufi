import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'app.dart';
import 'providers/currency_provider.dart';
import 'providers/ledger_provider.dart';
import 'providers/settings_provider.dart';
import 'repositories/sqlite_transaction_repository.dart';
import 'services/database_service.dart';
import 'services/exchange_rate_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Bootstrap());
}

class AppData {
  final DatabaseService database;
  final LedgerProvider ledger;
  final SettingsProvider settings;
  AppData(this.database, this.ledger, this.settings);
  static Future<AppData> initialize() async {
    final db = await DatabaseService.open();
    final ledger = LedgerProvider(SqliteTransactionRepository(db), db),
        settings = SettingsProvider(db);
    try {
      await settings.initialize();
      await ledger.initialize();
      return AppData(db, ledger, settings);
    } catch (_) {
      ledger.dispose();
      settings.dispose();
      await db.db.close();
      rethrow;
    }
  }
}

class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});
  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  late Future<AppData> _future = AppData.initialize();
  @override
  Widget build(BuildContext context) => FutureBuilder<AppData>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.hasData) {
        final data = snapshot.data!;
        return MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: data.settings),
            ChangeNotifierProvider.value(value: data.ledger),
            ChangeNotifierProvider(
              create: (_) => CurrencyProvider(
                data.database,
                ExchangeRateService(http.Client()),
              ),
            ),
          ],
          child: const MasroufiApp(),
        );
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFF047857),
          body: Center(
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 220),
                    builder: (_, value, child) =>
                        Opacity(opacity: value, child: child),
                    child: Image.asset(
                      'assets/logo.png',
                      width: 110,
                      height: 110,
                    ),
                  ),
                  const Text(
                    'مصروفي',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (snapshot.hasError) ...[
                    const Text(
                      'تعذر فتح قاعدة البيانات',
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () =>
                          setState(() => _future = AppData.initialize()),
                      child: const Text('إعادة المحاولة'),
                    ),
                  ] else
                    const CircularProgressIndicator(color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
