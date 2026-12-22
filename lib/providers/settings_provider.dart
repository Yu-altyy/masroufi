import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../core/money.dart';

class SettingsProvider extends ChangeNotifier {
  final DatabaseService database;
  SettingsProvider(this.database);
  String _language = 'ar', _currency = 'USD';
  ThemeMode _theme = ThemeMode.system;
  bool _busy = false;
  bool get busy => _busy;
  String get language => _language;
  String get currency => _currency;
  ThemeMode get theme => _theme;
  Future<void> initialize() async {
    final values = await database.settings();
    _language = values['language'] == 'en' ? 'en' : 'ar';
    _currency = ledgerCurrencies.contains(values['currency'])
        ? values['currency']!
        : 'USD';
    _theme = ThemeMode.values.firstWhere(
      (t) => t.name == values['theme'],
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> _save(Future<void> Function() action) async {
    if (_busy) throw StateError('Settings operation in progress');
    _busy = true;
    notifyListeners();
    try {
      await action();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> setLanguage(String value) => _save(() async {
    if (value != 'ar' && value != 'en') throw ArgumentError('Language');
    await database.setSetting('language', value);
    _language = value;
  });
  Future<void> setTheme(ThemeMode value) => _save(() async {
    await database.setSetting('theme', value.name);
    _theme = value;
  });
  Future<void> setCurrency(String value) => _save(() async {
    if (!ledgerCurrencies.contains(value)) throw ArgumentError('Currency');
    await database.setLedgerCurrency(value);
    _currency = value;
  });
}
