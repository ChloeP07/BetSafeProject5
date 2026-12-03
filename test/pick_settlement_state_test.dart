import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  test('pending pick preserves stake', () {
    final state = demoState(stateJson(picks: [pickJson(stake: 250)]));
    expect(state.pickFor('demo-1')?.stake, 250);
    expect(state.pickFor('demo-1')?.status, 'pending');
  });

  test('winning pick preserves payout', () {
    final state = demoState(
      stateJson(picks: [pickJson(status: 'won', payout: 200)]),
    );
    expect(state.picks.single.status, 'won');
    expect(state.picks.single.payout, 200);
  });

  test('losing pick preserves zero payout', () {
    final state = demoState(stateJson(picks: [pickJson(status: 'lost')]));
    expect(state.picks.single.status, 'lost');
    expect(state.picks.single.payout, 0);
  });

  test('refunded pick preserves returned stake', () {
    final state = demoState(
      stateJson(picks: [pickJson(status: 'refunded', payout: 100)]),
    );
    expect(state.picks.single.status, 'refunded');
    expect(state.picks.single.payout, state.picks.single.stake);
  });

  test('pick lookup distinguishes games', () {
    final state = demoState(
      stateJson(
        picks: [
          pickJson(),
          pickJson(gameId: 'demo-2', team: 'Kansas City Chiefs'),
        ],
      ),
    );
    expect(state.pickFor('demo-2')?.team, 'Kansas City Chiefs');
  });

  test('missing pick lookup returns null', () {
    final state = demoState(stateJson(picks: [pickJson()]));
    expect(state.pickFor('missing'), isNull);
  });

  test('empty pick list remains empty', () {
    final state = demoState(stateJson());
    expect(state.picks, isEmpty);
    expect(state.pickFor('demo-1'), isNull);
  });

  test('wallet reads settled server balance', () {
    final state = demoState(
      stateJson(coins: 1100, picks: [pickJson(status: 'won', payout: 200)]),
    );
    expect(state.coins, 1100);
  });

  test('zero wallet balance is preserved', () {
    final state = demoState(stateJson(coins: 0));
    expect(state.coins, 0);
  });

  test('collection reads reward metadata', () {
    final json = stateJson();
    json['collection'] = [
      {'team': 'Buffalo Bills', 'name': 'Bills reward', 'rarity': 'rare'},
    ];
    final reward = demoState(json).collection.single;
    expect(reward.team, 'Buffalo Bills');
    expect(reward.name, 'Bills reward');
    expect(reward.rarity, 'rare');
  });

  test('collection reads the card number and how it was earned', () {
    final json = stateJson();
    json['collection'] = [
      {
        'team': 'Chicago Bears',
        'name': 'Hot Streak',
        'rarity': 'Rare',
        'serial': 17,
        'position': '3 wins in a row',
      },
    ];
    final card = demoState(json).collection.single;
    expect(card.serial, 17);
    expect(card.position, '3 wins in a row');
  });

  test('older cards without a number still load', () {
    final json = stateJson();
    json['collection'] = [
      {'team': 'Buffalo Bills', 'name': 'Game Day', 'rarity': 'Starter'},
    ];
    final card = demoState(json).collection.single;
    expect(card.serial, isNull);
    expect(card.position, isEmpty);
  });

  test('picks and cards carry the ids that link them', () {
    final json = stateJson(picks: [pickJson()..['id'] = 'pick-7']);
    json['collection'] = [
      {
        'team': 'Buffalo Bills',
        'name': 'Game Day',
        'rarity': 'Starter',
        'pickId': 'pick-7',
      },
    ];
    final state = demoState(json);
    expect(state.picks.single.id, 'pick-7');
    expect(state.collection.single.pickId, 'pick-7');
  });

  test('older picks and cards without ids still load', () {
    final json = stateJson(picks: [pickJson()]);
    json['collection'] = [
      {'team': 'Buffalo Bills', 'name': 'Game Day', 'rarity': 'Starter'},
    ];
    final state = demoState(json);
    expect(state.picks.single.id, isEmpty);
    expect(state.collection.single.pickId, isEmpty);
  });
}
