class ExchangeRates {
  final Map<String, double> rates;
  final DateTime updatedAt, nextUpdate;
  ExchangeRates({
    required Map<String, double> rates,
    required this.updatedAt,
    required this.nextUpdate,
  }) : rates = Map.unmodifiable(rates);
  factory ExchangeRates.fromJson(Map<String, dynamic> json) {
    if (json['result'] != 'success' ||
        json['base_code'] != 'USD' ||
        json['rates'] is! Map) {
      throw const FormatException('Invalid exchange response');
    }
    final rates = <String, double>{};
    (json['rates'] as Map).forEach((key, value) {
      if (key is String &&
          RegExp(r'^[A-Z]{3}$').hasMatch(key) &&
          value is num &&
          value.isFinite &&
          value > 0) {
        rates[key] = value.toDouble();
      }
    });
    if (rates['USD'] != 1 || rates.length < 2) {
      throw const FormatException('Missing rates');
    }
    DateTime timestamp(String key) {
      final value = json[key];
      if (value is! int || value <= 0 || value > 253402300799) {
        throw const FormatException('Invalid exchange timestamp');
      }
      return DateTime.fromMillisecondsSinceEpoch(value * 1000, isUtc: true);
    }

    final updated = timestamp('time_last_update_unix');
    final next = timestamp('time_next_update_unix');
    if (!next.isAfter(updated)) {
      throw const FormatException('Invalid update interval');
    }
    return ExchangeRates(rates: rates, updatedAt: updated, nextUpdate: next);
  }
  double convert(double amount, String source, String target) {
    final a = rates[source], b = rates[target];
    if (!amount.isFinite ||
        amount < 0 ||
        a == null ||
        b == null ||
        a <= 0 ||
        b <= 0) {
      throw ArgumentError('Invalid conversion');
    }
    final result = amount / a * b;
    if (!result.isFinite) throw ArgumentError('Conversion overflow');
    return result;
  }
}
