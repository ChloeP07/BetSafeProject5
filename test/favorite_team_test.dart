import 'dart:convert';

import 'package:betsafeproject5/models/favorite_team.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes identifiers and round trips through stored JSON', () {
    final team = FavoriteTeam(
      league: ' NFL ',
      teamId: ' BUF ',
      name: ' Bills ',
    );
    expect(team.id, 'nfl:buf');
    expect(team.name, 'Bills');
    final restored = FavoriteTeam.fromJson(
      jsonDecode(jsonEncode(team.toJson())) as Map<String, dynamic>,
    );
    expect(restored, team);
    expect(restored.name, team.name);
  });

  test('display name changes do not create duplicate favorites', () {
    final original = FavoriteTeam(league: 'nfl', teamId: 'buf', name: 'Bills');
    final renamed = FavoriteTeam(
      league: 'nfl',
      teamId: 'buf',
      name: 'Buffalo Bills',
    );
    expect({original, renamed}, hasLength(1));
  });

  test('the same team code in different leagues stays distinct', () {
    final basketball = FavoriteTeam(
      league: 'nba',
      teamId: 'bos',
      name: 'Celtics',
    );
    final hockey = FavoriteTeam(league: 'nhl', teamId: 'bos', name: 'Bruins');
    expect(basketball, isNot(hockey));
    expect({basketball, hockey}, hasLength(2));
  });

  test('rejects incomplete, mistyped, blank, and ambiguous records', () {
    for (final record in <Map<String, dynamic>>[
      {},
      {'league': 1, 'teamId': 'buf', 'name': 'Bills'},
      {'league': 'nfl', 'teamId': '', 'name': 'Bills'},
      {'league': 'nfl', 'teamId': 'buf:other', 'name': 'Bills'},
      {'league': 'nfl', 'teamId': 'buf', 'name': '  '},
    ]) {
      expect(() => FavoriteTeam.fromJson(record), throwsFormatException);
    }
  });
}
