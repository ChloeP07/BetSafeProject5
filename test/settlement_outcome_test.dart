import 'package:betsafeproject5/models/game_status.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  test('away winner', () {
    final game = gameFrom(nflGameJson(
      status: 'final',
      awayScore: 28,
      homeScore: 14,
    ));
    expect(game.winner, 'Kansas City Chiefs');
    expect(game.isTied, false);
  });

  test('home winner', () {
    final game = gameFrom(nflGameJson(
      status: 'final',
      awayScore: 14,
      homeScore: 28,
    ));
    expect(game.winner, 'Buffalo Bills');
    expect(game.isTied, false);
  });

  test('final tie', () {
    final game = gameFrom(nflGameJson(
      status: 'final',
      awayScore: 21,
      homeScore: 21,
    ));
    expect(game.winner, null);
    expect(game.isTied, true);
  });

  test('scoreless final tie', () {
    final game = gameFrom(nflGameJson(
      status: 'final',
      awayScore: 0,
      homeScore: 0,
    ));
    expect(game.winner, null);
    expect(game.isTied, true);
  });

  test('missing away score', () {
    final game = gameFrom(nflGameJson(
      status: 'final',
      awayScore: null,
      homeScore: 14,
    ));
    expect(game.winner, null);
    expect(game.isTied, false);
  });

  test('missing home score', () {
    final game = gameFrom(nflGameJson(
      status: 'final',
      awayScore: 14,
      homeScore: null,
    ));
    expect(game.winner, null);
    expect(game.isTied, false);
  });

  test('missing both scores', () {
    final game = gameFrom(nflGameJson(
      status: 'final',
      awayScore: null,
      homeScore: null,
    ));
    expect(game.winner, null);
    expect(game.isTied, false);
  });

  test('live lead', () {
    final game = gameFrom(nflGameJson(
      status: 'live',
      awayScore: 28,
      homeScore: 14,
    ));
    expect(game.winner, null);
    expect(game.isTied, false);
  });

  test('live equal scores', () {
    final game = gameFrom(nflGameJson(
      status: 'live',
      awayScore: 14,
      homeScore: 14,
    ));
    expect(game.winner, null);
    expect(game.isTied, false);
  });

  test('canceled game with scores', () {
    final game = gameFrom(nflGameJson(
      status: 'canceled',
      awayScore: 28,
      homeScore: 14,
    ));
    expect(game.winner, null);
    expect(game.isTied, false);
  });

}
