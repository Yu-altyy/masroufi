import 'package:intl/intl.dart';

// Store integer minor units. IQD uses three fractional digits.
const ledgerCurrencies = ['USD', 'IQD', 'SYP', 'EUR', 'TRY', 'SAR', 'AED'];
int currencyDigits(String currency) => currency == 'IQD' ? 3 : 2;
int currencyScale(String currency) => currency == 'IQD' ? 1000 : 100;
String normalizeNumber(String text) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  for (var i = 0; i < 10; i++) {
    text = text.replaceAll(arabic[i], '$i').replaceAll(persian[i], '$i');
  }
  return text.trim().replaceAll('٫', '.').replaceAll(',', '.');
}

int? parseMinor(String text, {String currency = 'USD'}) {
  final normalized = normalizeNumber(text);
  final digits = currencyDigits(currency);
  if (!RegExp('^\\d{1,10}(\\.\\d{1,$digits})?\$').hasMatch(normalized)) {
    return null;
  }
  final parts = normalized.split('.');
  final whole = int.parse(parts.first);
  final fraction = parts.length == 2
      ? int.parse(parts.last.padRight(digits, '0'))
      : 0;
  final value = whole * currencyScale(currency) + fraction;
  return value > 0 ? value : null;
}

String minorInput(int amount, {String currency = 'USD'}) =>
    '${amount ~/ currencyScale(currency)}.${(amount % currencyScale(currency)).toString().padLeft(currencyDigits(currency), '0')}';
String money(int amount, String currency, String locale) =>
    NumberFormat.currency(
      locale: locale,
      name: currency,
      symbol: currency == 'IQD' && locale == 'ar' ? 'د.ع' : currency,
      decimalDigits: currencyDigits(currency),
    ).format(amount / currencyScale(currency));
