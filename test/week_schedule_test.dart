import 'package:betsafeproject5/models/week_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  test('Monday-Sunday stays complete through a year boundary', () {
    final days = weekDays(weekStart(DateTime(2027, 1, 1)));
    expect(days, hasLength(7));
    expect(days.first, DateTime(2026, 12, 28));
    expect(days.last, DateTime(2027, 1, 3));
    expect(days.map((d) => d.weekday), [1, 2, 3, 4, 5, 6, 7]);
  });
  test('next game ignores finals, past starts and earlier selected days', () {
    final now = DateTime(2030, 1, 1, 12);
    final games = [
      gameFrom(nflGameJson(id: 'past', kickoff: DateTime(2030, 1, 1, 10))),
      gameFrom(
        nflGameJson(
          id: 'final',
          status: 'final',
          kickoff: DateTime(2030, 1, 2, 10),
        ),
      ),
      gameFrom(nflGameJson(id: 'later', kickoff: DateTime(2030, 1, 4, 10))),
      gameFrom(nflGameJson(id: 'next', kickoff: DateTime(2030, 1, 3, 10))),
    ];
    expect(nextScheduledGame(games, DateTime(2030, 1, 1), now)?.id, 'next');
    expect(nextScheduledGame(games, DateTime(2030, 1, 3), now)?.id, 'later');
    expect(nextScheduledGame(games, DateTime(2030, 1, 5), now), isNull);
  });
}
