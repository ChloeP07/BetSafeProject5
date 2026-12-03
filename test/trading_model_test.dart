import 'package:betsafeproject5/models/trading.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

Map<String, dynamic> _card(String id, String team) =>
    {'id': id, 'team': team, 'name': 'Game Day', 'rarity': 'Starter'};

void main() {
  test('reads the player, the other traders and open offers', () {
    final json = stateJson()
      ..['playerId'] = 'serene'
      ..['traders'] = [
        {
          'id': 'chloe',
          'name': 'Chloe',
          'cards': [_card('bears', 'Chicago Bears')],
        },
      ]
      ..['trades'] = [
        {
          'id': 't1',
          'direction': 'incoming',
          'otherPlayer': 'Chloe',
          'offerCard': _card('bears', 'Chicago Bears'),
          'wantCard': _card('bills', 'Buffalo Bills'),
        },
      ];
    final state = demoState(json);
    expect(state.playerId, 'serene');
    expect(state.traders.single.name, 'Chloe');
    expect(state.traders.single.cards.single.id, 'bears');
    final trade = state.trades.single;
    expect(trade.incoming, isTrue);
    expect(trade.otherPlayer, 'Chloe');
    expect(trade.offerCard?.team, 'Chicago Bears');
    expect(trade.wantCard?.id, 'bills');
  });

  test('an older server without players still loads as the demo player', () {
    final state = demoState(stateJson());
    expect(state.playerId, 'demo');
    expect(state.traders, isEmpty);
    expect(state.trades, isEmpty);
  });

  test('a trade whose card is gone keeps a null card', () {
    final offer = TradeOffer.fromJson({
      'id': 't2',
      'direction': 'outgoing',
      'otherPlayer': 'Chloe',
      'offerCard': null,
      'wantCard': _card('bills', 'Buffalo Bills'),
    });
    expect(offer.incoming, isFalse);
    expect(offer.offerCard, isNull);
  });
}
