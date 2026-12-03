import 'dart:convert';

import 'package:betsafeproject5/screens/collection_screen.dart';
import 'package:betsafeproject5/screens/trade_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/fixtures.dart';

Map<String, dynamic> _card(String id, String team, [String name = 'Game Day']) =>
    {'id': id, 'team': team, 'name': name, 'rarity': 'Starter'};

/// Serene holds the Bills card; Chloe holds the Bears card.
Map<String, dynamic> _state({List<Map<String, dynamic>> trades = const []}) {
  final json = stateJson()
    ..['playerId'] = 'serene'
    ..['collection'] = [_card('bills', 'Buffalo Bills')]
    ..['traders'] = [
      {
        'id': 'chloe',
        'name': 'Chloe',
        'cards': [_card('bears', 'Chicago Bears', 'Hot Streak')],
      },
    ]
    ..['trades'] = trades;
  return json;
}

Future<List<http.Request>> _open(
  WidgetTester tester,
  Map<String, dynamic> json,
) async {
  tester.view.physicalSize = const Size(420, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final requests = <http.Request>[];
  final api = apiWith(json, onRequest: requests.add);
  addTearDown(api.dispose);
  await api.refresh();
  requests.clear();
  await tester.pumpWidget(ForuiTestApp(home: TradeScreen(api: api)));
  await tester.pumpAndSettle();
  return requests;
}

void main() {
  testWidgets('choosing a player and two cards sends an offer', (tester) async {
    final requests = await _open(tester, _state());
    final send = find.widgetWithText(FilledButton, 'Send offer');
    expect(tester.widget<FilledButton>(send).onPressed, isNull);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Chloe'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pick-card-bills')));
    await tester.tap(find.byKey(const ValueKey('pick-card-bears')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(send).onPressed, isNotNull);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(requests.single.url.path, '/api/trades');
    expect(jsonDecode(requests.single.body), {
      'toPlayerId': 'chloe',
      'offerCardId': 'bills',
      'wantCardId': 'bears',
    });
    expect(find.text('Offer sent to Chloe.'), findsOneWidget);
  });

  testWidgets('their cards show only after choosing who to trade with', (
    tester,
  ) async {
    await _open(tester, _state());
    expect(find.byKey(const ValueKey('pick-card-bears')), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Chloe'));
    await tester.pumpAndSettle();
    expect(find.text('Chloe’s card to get'), findsOneWidget);
    expect(find.byKey(const ValueKey('pick-card-bears')), findsOneWidget);
  });

  testWidgets('an offer for you can be accepted or declined', (tester) async {
    final requests = await _open(
      tester,
      _state(
        trades: [
          {
            'id': 't1',
            'direction': 'incoming',
            'otherPlayer': 'Chloe',
            'offerCard': _card('bears', 'Chicago Bears', 'Hot Streak'),
            'wantCard': _card('bills', 'Buffalo Bills'),
          },
        ],
      ),
    );
    expect(find.text('Offers for you'), findsOneWidget);
    expect(
      find.text(
        'Chloe offers Chicago Bears Hot Streak for your Buffalo Bills Game Day.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(requests.single.url.path, '/api/trades/t1/accept');
  });

  testWidgets('your own offer can be canceled', (tester) async {
    final requests = await _open(
      tester,
      _state(
        trades: [
          {
            'id': 't2',
            'direction': 'outgoing',
            'otherPlayer': 'Chloe',
            'offerCard': _card('bills', 'Buffalo Bills'),
            'wantCard': _card('bears', 'Chicago Bears', 'Hot Streak'),
          },
        ],
      ),
    );
    expect(find.text('Your offers'), findsOneWidget);
    await tester.tap(find.text('Cancel offer'));
    await tester.pumpAndSettle();
    expect(requests.single.url.path, '/api/trades/t2/cancel');
  });

  testWidgets('with no other players it says how trading starts', (
    tester,
  ) async {
    await _open(tester, _state()..['traders'] = <Map<String, dynamic>>[]);
    expect(find.text('No one to trade with yet'), findsOneWidget);
    expect(find.text('Send offer'), findsNothing);
  });

  testWidgets('with no cards it says to win one first', (tester) async {
    await _open(tester, _state()..['collection'] = <Map<String, dynamic>>[]);
    expect(find.text('No cards to trade yet'), findsOneWidget);
  });

  testWidgets('Collection opens trading and counts offers waiting', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final json = _state(
      trades: [
        {
          'id': 't1',
          'direction': 'incoming',
          'otherPlayer': 'Chloe',
          'offerCard': _card('bears', 'Chicago Bears'),
          'wantCard': _card('bills', 'Buffalo Bills'),
        },
      ],
    );
    final api = apiWith(json);
    addTearDown(api.dispose);
    await api.refresh();
    await tester.pumpWidget(
      ForuiTestApp(home: Scaffold(body: CollectionScreen(api: api))),
    );
    await tester.pumpAndSettle();
    final semantics = tester.ensureSemantics();
    await tester.pump();
    expect(find.bySemanticsLabel('Trade, 1 offer waiting'), findsOneWidget);
    semantics.dispose();
    await tester.tap(find.text('Trade'));
    await tester.pumpAndSettle();
    expect(find.byType(TradeScreen), findsOneWidget);
  });
}
