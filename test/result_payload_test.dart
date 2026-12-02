import 'package:betsafeproject5/models/demo_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('settled picks retain their outcome and payout in the client', () {
    for (final entry in {'won': 200, 'lost': 0, 'refunded': 100}.entries) {
      final pick = Pick.fromJson({
        'gameId': 'game-1',
        'team': 'Buffalo Bills',
        'stake': 100,
        'status': entry.key,
        'payout': entry.value,
      });
      expect(pick.status, entry.key);
      expect(pick.payout, entry.value);
      expect(pick.stake, 100);
    }
  });

  test('winning reward payload retains team, name and rarity', () {
    final card = Collectible.fromJson({
      'team': 'Buffalo Bills',
      'name': 'Game Day',
      'rarity': 'Starter',
    });
    expect(card.team, 'Buffalo Bills');
    expect(card.name, 'Game Day');
    expect(card.rarity, 'Starter');
  });
}
