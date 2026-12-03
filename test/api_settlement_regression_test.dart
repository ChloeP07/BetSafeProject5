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
    final api = makeApi(
      (_) async => http.Response(jsonEncode(stateJson(coins: 1250)), 200),
    );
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

  test('pick sends selected team and stake', () async {
    final api = makeApi((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/picks');
      expect(jsonDecode(request.body), {
        'gameId': 'demo-1',
        'team': 'Buffalo Bills',
        'stake': 50,
      });
      return http.Response(jsonEncode(stateJson()), 200);
    });
    expect(await api.placePick('demo-1', 'Buffalo Bills', 50), isTrue);
  });

  test('server rejection preserves message', () async {
    final api = makeApi(
      (_) async => http.Response(jsonEncode({'error': 'Pick rejected'}), 400),
    );
    expect(await api.refresh(), isFalse);
    expect(api.error, 'Pick rejected');
  });

  test('missing server error uses fallback', () async {
    final api = makeApi((_) async => http.Response('{}', 500));
    expect(await api.refresh(), isFalse);
    expect(api.error, ApiMessages.serverProblem(500));
  });

  test('invalid JSON releases busy state', () async {
    final api = makeApi((_) async => http.Response('not json', 200));
    expect(await api.refresh(), isFalse);
    expect(api.busy, isFalse);
    expect(api.error, isNotNull);
  });

  test('network failure releases busy state', () async {
    final api = makeApi((_) async => throw http.ClientException('offline'));
    expect(await api.refresh(), isFalse);
    expect(api.busy, isFalse);
    expect(api.error, ApiMessages.offline);
  });

  test('failed refresh preserves last balance', () async {
    var fail = false;
    final api = makeApi(
      (_) async => fail
          ? http.Response('{}', 500)
          : http.Response(jsonEncode(stateJson(coins: 900)), 200),
    );
    expect(await api.refresh(), isTrue);
    fail = true;
    expect(await api.refresh(), isFalse);
    expect(api.state?.coins, 900);
  });

  test('successful retry clears error', () async {
    var fail = true;
    final api = makeApi(
      (_) async => fail
          ? http.Response('{}', 500)
          : http.Response(jsonEncode(stateJson()), 200),
    );
    expect(await api.refresh(), isFalse);
    fail = false;
    expect(await api.refresh(), isTrue);
    expect(api.error, isNull);
  });

  test('advance reads updated settlement balance', () async {
    final api = makeApi((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/demo/games/demo-1/advance');
      return http.Response(
        jsonEncode(
          stateJson(coins: 1100, picks: [pickJson(status: 'won', payout: 200)]),
        ),
        200,
      );
    });
    expect(await api.advance('demo-1'), isTrue);
    expect(api.state?.coins, 1100);
    expect(api.state?.picks.single.status, 'won');
  });
}
