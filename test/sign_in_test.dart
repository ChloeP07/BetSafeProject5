import 'dart:convert';

import 'package:betsafeproject5/screens/home_screen.dart';
import 'package:betsafeproject5/screens/player_gate.dart';
import 'package:betsafeproject5/screens/sign_in_screen.dart';
import 'package:betsafeproject5/services/betsafe_api.dart';
import 'package:betsafeproject5/services/player_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fixtures.dart';

/// A server that signs anyone in by name, or refuses [refuse].
BetSafeApi _server({String refuse = '', List<http.Request>? log}) => BetSafeApi(
  client: MockClient((request) async {
    log?.add(request);
    if (request.url.path == '/api/players') {
      final name = (jsonDecode(request.body) as Map)['name'] as String;
      if (name == refuse) {
        return http.Response(jsonEncode({'error': 'Use a name from 2 to 20 characters.'}), 400);
      }
      final json = stateJson()
        ..['playerId'] = name.toLowerCase()
        ..['account'] = {
          ...(stateJson()['account'] as Map<String, dynamic>),
          'name': name,
        };
      return http.Response(jsonEncode(json), 201);
    }
    return http.Response(jsonEncode(stateJson()), 200);
  }),
);

Future<(BetSafeApi, MemoryPlayerStore)> _gate(
  WidgetTester tester, {
  String? saved,
  String refuse = '',
}) async {
  tester.view.physicalSize = const Size(420, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final api = _server(refuse: refuse);
  addTearDown(api.dispose);
  final store = MemoryPlayerStore(saved);
  await tester.pumpWidget(
    ForuiTestApp(home: PlayerGate(api: api, store: store)),
  );
  await tester.pumpAndSettle();
  return (api, store);
}

void main() {
  testWidgets('a new player starts on the sign-in screen', (tester) async {
    await _gate(tester);
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('Welcome to BetSafe'), findsOneWidget);
  });

  testWidgets('Start playing waits for a name', (tester) async {
    await _gate(tester);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('signing in opens the app and remembers the name', (
    tester,
  ) async {
    final (api, store) = await _gate(tester);
    await tester.enterText(find.byType(TextField), 'Serene');
    await tester.pump();
    await tester.tap(find.text('Start playing'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(api.playerId, 'serene');
    expect(store.name, 'Serene');
  });

  testWidgets('a refused name shows why and stays on sign-in', (tester) async {
    await _gate(tester, refuse: 'x');
    await tester.enterText(find.byType(TextField), 'x');
    await tester.pump();
    await tester.tap(find.text('Start playing'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('Use a name from 2 to 20 characters.'), findsOneWidget);
  });

  testWidgets('a guest plays as the demo player without saving a name', (
    tester,
  ) async {
    final (api, store) = await _gate(tester);
    await tester.tap(find.text('Play as a guest'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(api.playerId, isNull);
    expect(store.name, isNull);
  });

  testWidgets('a saved player is signed back in at launch', (tester) async {
    final (api, _) = await _gate(tester, saved: 'Chloe');
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(api.playerId, 'chloe');
  });

  testWidgets('a saved name that fails keeps it ready to try again', (
    tester,
  ) async {
    await _gate(tester, saved: 'x', refuse: 'x');
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'x',
    );
  });

  testWidgets('Switch player signs out and forgets the name', (tester) async {
    final (api, store) = await _gate(tester, saved: 'Chloe');
    await tester.tap(find.byTooltip('Profile menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Switch player'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(api.playerId, isNull);
    expect(store.name, isNull);
  });
}
