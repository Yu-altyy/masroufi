import 'package:flutter/foundation.dart';
import '../models/exchange_rates.dart';
import '../services/database_service.dart';
import '../services/exchange_rate_service.dart';

class CurrencyProvider extends ChangeNotifier {
  final DatabaseService database;
  final ExchangeRateService service;
  CurrencyProvider(this.database, this.service);
  ExchangeRates? _data;
  bool _busy = false,
      _cached = false,
      _failed = false,
      _refreshDeferred = false,
      _disposed = false;
  DateTime? _lastAttempt;
  ExchangeRates? get data => _data;
  bool get busy => _busy;
  bool get cached => _cached;
  bool get failed => _failed;
  bool get refreshDeferred => _refreshDeferred;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load({bool force = false}) async {
    if (_busy || _disposed) return;
    final previouslyFailed = _failed;
    _busy = true;
    _failed = false;
    _refreshDeferred = false;
    _emit();
    try {
      if (_data == null) {
        try {
          final raw = await database.readCache();
          if (raw != null) {
            _data = ExchangeRateService.decode(raw);
            _cached = true;
          }
        } catch (_) {
          /* invalid cache is ignored */
        }
      }
      if (!force &&
          !previouslyFailed &&
          _data != null &&
          DateTime.now().isBefore(_data!.nextUpdate)) {
        return;
      }
      if (force &&
          _data != null &&
          !previouslyFailed &&
          _lastAttempt != null &&
          DateTime.now().difference(_lastAttempt!) < const Duration(hours: 1)) {
        _refreshDeferred = true;
        return;
      }
      // Prevent repeated requests from rapid navigation or repeated taps.
      if (_lastAttempt != null &&
          DateTime.now().difference(_lastAttempt!) <
              const Duration(seconds: 60)) {
        _failed = previouslyFailed;
        _refreshDeferred = true;
        return;
      }
      _lastAttempt = DateTime.now();
      final raw = await service.fetch();
      _data = ExchangeRateService.decode(raw);
      _cached = false;
      try {
        await database.writeCache(raw);
      } catch (_) {
        /* live conversion still works */
      }
    } catch (_) {
      _failed = true;
      _cached = _data != null;
    } finally {
      _busy = false;
      _emit();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    service.close();
    super.dispose();
  }
}
