import 'dart:convert';

import 'package:betsafeproject5/services/betsafe_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fixtures.dart';

BetSafeApi makeApi(Future<http.Response> Function(http.Request) handler) {
  final api = BetSafeApi(client: MockClient(handler));
  addTearDown(api.dispose);
  return api;
}

void main() {
  test('refresh loads server wallet', () async {
    final api = makeApi((_) async => http.Response(jsonEncode(stateJson(coins: 1250)), 200));
    expect(await api.refresh(), isTrue);
    expect(api.state?.coins, 1250);
  });

  test('refresh sends GET state request', () async {
    final api = makeApi((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/state');
      return http.Response(jsonEncode(stateJson()), 200);
    });
    expect(await api.refresh(), isTrue);
  });

}
