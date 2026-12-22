import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:masroufi/services/exchange_rate_service.dart';

void main() {
  final payload = jsonEncode({
    'result': 'success',
    'base_code': 'USD',
    'rates': {'USD': 1, 'EUR': 0.8, 'SYP': 120},
    'time_last_update_unix': 1000,
    'time_next_update_unix': 2000,
  });
  test('GET public endpoint and parse a successful response', () async {
    final service = ExchangeRateService(
      MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url, ExchangeRateService.endpoint);
        expect(request.body, isEmpty);
        return http.Response(payload, 200);
      }),
    );
    addTearDown(service.close);
    final data = ExchangeRateService.decode(await service.fetch());
    expect(data.convert(10, 'EUR', 'SYP'), 1500);
  });
  test('reject HTTP errors', () async {
    final service = ExchangeRateService(
      MockClient((_) async => http.Response('', 503)),
    );
    addTearDown(service.close);
    await expectLater(service.fetch(), throwsStateError);
  });
  test('reject a malformed success response', () async {
    final service = ExchangeRateService(
      MockClient((_) async => http.Response('{}', 200)),
    );
    addTearDown(service.close);
    await expectLater(service.fetch(), throwsFormatException);
  });
  test('reject invalid timestamps and update intervals', () {
    final invalid = jsonDecode(payload) as Map<String, dynamic>;
    invalid['time_next_update_unix'] = 500;
    expect(
      () => ExchangeRateService.decode(jsonEncode(invalid)),
      throwsFormatException,
    );
    invalid['time_next_update_unix'] = '2000';
    expect(
      () => ExchangeRateService.decode(jsonEncode(invalid)),
      throwsFormatException,
    );
  });
}
