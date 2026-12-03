import 'dart:convert';

import 'package:betsafeproject5/services/betsafe_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fixtures.dart';

/// An API whose server answers every request with [json] and records it.
(BetSafeApi, List<http.Request>) _api(
  Map<String, dynamic> json, {
  String? playerId,
  int status = 200,
}) {
  final requests = <http.Request>[];
  final api = BetSafeApi(
    playerId: playerId,
    client: MockClient((request) async {
      requests.add(request);
      return http.Response(jsonEncode(json), status);
    }),
  );
  return (api, requests);
}

void main() {
  test('a signed-in player sends their id with every request', () async {
    final (api, requests) = _api(stateJson(), playerId: 'serene');
    addTearDown(api.dispose);
    await api.refresh();
    await api.placePick('demo-1', 'Buffalo Bills', 50);
    for (final request in requests) {
      expect(request.headers['X-Player-Id'], 'serene');
    }
  });

  test('the demo player sends no player id', () async {
    final (api, requests) = _api(stateJson());
    addTearDown(api.dispose);
    await api.refresh();
    expect(requests.single.headers.containsKey('X-Player-Id'), isFalse);
  });

  test('signing in posts the name and keeps the returned player', () async {
    final (api, requests) = _api(stateJson()..['playerId'] = 'serene');
    addTearDown(api.dispose);
    expect(await api.signIn('Serene'), isTrue);
    expect(requests.single.url.path, '/api/players');
    expect(jsonDecode(requests.single.body), {'name': 'Serene'});
    expect(api.playerId, 'serene');
  });

  test('a refused sign-in keeps the player as they were', () async {
    final (api, _) = _api({
      'error': 'Use a name from 2 to 20 characters.',
    }, status: 400);
    addTearDown(api.dispose);
    expect(await api.signIn('!'), isFalse);
    expect(api.playerId, isNull);
    expect(api.error, 'Use a name from 2 to 20 characters.');
  });

  test('a trade offer sends both cards and the other player', () async {
    final (api, requests) = _api(stateJson(), playerId: 'serene');
    addTearDown(api.dispose);
    await api.offerTrade(
      toPlayerId: 'chloe',
      offerCardId: 'bills',
      wantCardId: 'bears',
    );
    expect(requests.single.url.path, '/api/trades');
    expect(jsonDecode(requests.single.body), {
      'toPlayerId': 'chloe',
      'offerCardId': 'bills',
      'wantCardId': 'bears',
    });
  });

  test('answers go to the trade and the chosen answer', () async {
    final (api, requests) = _api(stateJson(), playerId: 'chloe');
    addTearDown(api.dispose);
    await api.answerTrade('t1', TradeAnswer.accept);
    await api.answerTrade('t2', TradeAnswer.decline);
    await api.answerTrade('t3', TradeAnswer.cancel);
    expect(requests.map((request) => request.url.path), [
      '/api/trades/t1/accept',
      '/api/trades/t2/decline',
      '/api/trades/t3/cancel',
    ]);
  });

  test('refused sign-in preserves an existing player', () async {
    final (api, _) = _api({'error': 'Invalid name'},
        playerId: 'chloe', status: 400);
    addTearDown(api.dispose);
    expect(await api.signIn('!'), isFalse);
    expect(api.playerId, 'chloe');
  });

  test('busy sign-in leaves the current player unchanged', () async {
    final (api, requests) = _api(stateJson(), playerId: 'chloe');
    addTearDown(api.dispose);
    final refresh = api.refresh();
    expect(await api.signIn('Serene'), isFalse);
    expect(api.playerId, 'chloe');
    await refresh;
    expect(requests, hasLength(1));
  });

  test('base URL trailing slashes do not duplicate path separators', () async {
    final api = BetSafeApi(
      baseUrl: 'http://localhost:3000///',
      client: MockClient((request) async {
        expect(request.url.path, '/api/state');
        return http.Response(jsonEncode(stateJson()), 200);
      }),
    );
    addTearDown(api.dispose);
    expect(await api.refresh(), isTrue);
  });

  test('authenticated requests accept JSON', () async {
    final (api, requests) = _api(stateJson(), playerId: 'chloe');
    addTearDown(api.dispose);
    await api.refresh();
    await api.placePick('demo-1', 'Buffalo Bills', 50);
    for (final request in requests) {
      expect(request.headers['Accept'], 'application/json');
      expect(request.headers['X-Player-Id'], 'chloe');
    }
  });

  test('redirect response cannot replace account state', () async {
    final (api, _) = _api(stateJson(), status: 302);
    addTearDown(api.dispose);
    expect(await api.refresh(), isFalse);
    expect(api.state, isNull);
    expect(api.error, ApiMessages.requestFailed);
  });

  test('blank error uses the request failure message', () async {
    final (api, _) = _api({'error': '  '}, status: 400);
    addTearDown(api.dispose);
    expect(await api.refresh(), isFalse);
    expect(api.error, ApiMessages.requestFailed);
  });
}
