import 'package:betsafeproject5/models/game_list.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  test(
    'word order and extra spaces match within one team, not across opponents',
    () {
      final game = gameFrom(nflGameJson());
      for (final query in [
        'Bills Buffalo',
        ' buffalo   bills ',
        'BUF Bills',
        'Bills\tBuffalo',
      ]) {
        expect(matchesTeamSearch(game, query), isTrue, reason: query);
      }
      for (final query in ['Chiefs Bills', 'KC Buffalo', 'Bills Detroit']) {
        expect(matchesTeamSearch(game, query), isFalse, reason: query);
      }
    },
  );

  test('search recognizes provider abbreviations for either college team', () {
    final game = gameFrom({
      ...nflGameJson(league: 'ncaaf'),
      'away': 'Louisiana State Tigers',
      'home': 'Alabama Crimson Tide',
      'awayAbbreviation': 'LSU',
      'homeAbbreviation': 'BAMA',
    });
    for (final query in ['LSU', '  lsu  ', 'BaMa', 'Louisiana', 'Crimson']) {
      expect(matchesTeamSearch(game, query), isTrue, reason: query);
    }
    for (final query in ['Duke', 'Kansas', 'LSU Tigers extra']) {
      expect(matchesTeamSearch(game, query), isFalse, reason: query);
    }
  });

  test('missing provider abbreviations retain NFL code and blank searches', () {
    final game = gameFrom(nflGameJson());
    for (final query in ['BUF', 'KC', 'Bills', '', '   ']) {
      expect(matchesTeamSearch(game, query), isTrue, reason: query);
    }
    expect(matchesTeamSearch(game, 'DET'), isFalse);
  });
}
