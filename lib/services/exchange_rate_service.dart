import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/exchange_rates.dart';

class ExchangeRateService {
  final http.Client client;
  ExchangeRateService(this.client);
  static final endpoint = Uri.parse('https://open.er-api.com/v6/latest/USD');
  static ExchangeRates decode(String body) =>
      ExchangeRates.fromJson(jsonDecode(body) as Map<String, dynamic>);
  Future<String> fetch() async {
    final response = await client
        .get(endpoint)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw StateError('HTTP ${response.statusCode}');
    }
    decode(response.body); // Never cache an invalid response.
    return response.body;
  }

  void close() => client.close();
}
