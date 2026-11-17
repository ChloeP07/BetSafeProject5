import 'package:betsafeproject5/models/demo_state.dart';
import 'package:betsafeproject5/models/game_status.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

Game game(String? detail, {String status = 'live', bool demo = false}) =>
    Game.fromJson({
      ...nflGameJson(status: status),
      if (demo) 'source': 'simulation',
      'statusDetail': detail,
    });

void main() {
  test('reads provider quarter and clock in either order', () {
    expect(game('8:42 - 2nd').liveProgress, 'Q2 · 8:42');
    expect(game('4th Qtr - 0:00').liveProgress, 'Q4 · 0:00');
    expect(game('Q1 15:00').statusLabel, 'Q1 · 15:00');
    expect(game('3rd Quarter').liveProgress, 'Q3');
  });
  test('shows breaks and overtime without pretending the clock is running', () {
    expect(game('Halftime').liveProgress, 'Halftime');
    expect(game('End of 3rd').liveProgress, 'End of Q3');
    expect(game('OT - 9:35').liveProgress, 'OT · 9:35');
    expect(game('2OT - 3:14').liveProgress, '2OT · 3:14');
  });
  test('missing or malformed timing stays honest', () {
    for (final detail in [null, '', 'In Progress', '7:15 PM', 'unknown']) {
      expect(game(detail).liveProgress, isNull);
      expect(game(detail).statusLabel, 'In progress');
    }
    expect(game('Q2 18:22').liveProgress, 'Q2');
    expect(game('Q2 15:01').liveProgress, 'Q2');
    expect(game('Q2 4:99').liveProgress, 'Q2');
  });
  test('stale timing never overrides final, scheduled or demo states', () {
    expect(game('Q4 0:02', status: 'final').liveProgress, isNull);
    expect(game('Q1 15:00', status: 'scheduled').liveProgress, isNull);
    expect(game('Q4 0:02', demo: true).liveProgress, isNull);
  });
}
