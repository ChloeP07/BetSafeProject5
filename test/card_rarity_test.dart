import 'package:betsafeproject5/models/card_rarity.dart';
import 'package:betsafeproject5/models/demo_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads each rarity the server sends, ignoring case', () {
    expect(CardRarity.from('Starter'), CardRarity.starter);
    expect(CardRarity.from('rare'), CardRarity.rare);
    expect(CardRarity.from(' EPIC '), CardRarity.epic);
    expect(CardRarity.from('Legendary'), CardRarity.legendary);
  });

  test('unknown or missing rarities are drawn as Starter', () {
    expect(CardRarity.from('common'), CardRarity.starter);
    expect(CardRarity.from(''), CardRarity.starter);
    expect(CardRarity.from(null), CardRarity.starter);
  });

  test('only Starter cards have no shine', () {
    for (final rarity in CardRarity.values) {
      expect(rarity.sheen.isEmpty, rarity == CardRarity.starter);
    }
  });

  test('rarity label text is readable on its label color', () {
    for (final rarity in CardRarity.values) {
      final light = rarity.pill.computeLuminance();
      final dark = rarity.pillInk.computeLuminance();
      expect((light + .05) / (dark + .05), greaterThanOrEqualTo(4.5));
    }
  });

  test('each rarity explains how to earn it', () {
    expect(CardRarity.starter.howToEarn, 'Win any pick.');
    expect(CardRarity.rare.howToEarn, 'Win 3 picks in a row.');
    expect(CardRarity.epic.howToEarn, 'Win a 250-coin pick.');
    expect(CardRarity.legendary.howToEarn, 'Win 6 picks in a row.');
  });

  Collectible card(String name, String rarity, String pickId) =>
      Collectible(team: 'Chicago Bears', name: name, rarity: rarity, pickId: pickId);

  test('finds the rarest card a pick earned', () {
    final collection = [
      card('Game Day', 'Starter', 'p1'),
      card('Hot Streak', 'Rare', 'p1'),
      card('Big Call', 'Epic', 'p2'),
    ];
    expect(rarestCardFor(collection, 'p1')?.name, 'Hot Streak');
    expect(rarestCardFor(collection, 'p2')?.name, 'Big Call');
  });

  test('a pick with no cards, or no id, has nothing to show', () {
    final collection = [card('Game Day', 'Starter', 'p1')];
    expect(rarestCardFor(collection, 'p9'), isNull);
    expect(rarestCardFor(collection, ''), isNull);
  });
}
