import 'package:betsafeproject5/models/demo_state.dart';
import 'package:betsafeproject5/models/favorite_team.dart';
import 'package:betsafeproject5/models/favorite_team_options.dart';
import 'package:betsafeproject5/models/leagues.dart';
import 'package:betsafeproject5/models/team_looks.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

Game college(League league) => Game.fromJson({
  ...nflGameJson(),
  'source': 'espn',
  'league': league.name,
  'home': 'Duke Blue Devils',
  'away': 'North Carolina Tar Heels',
  'homeTeamId': '150',
  'awayTeamId': '153',
  'homeAbbreviation': 'DUKE',
  'awayAbbreviation': 'UNC',
  'homeLogoUrl': 'https://example.com/duke.png',
});

void main() {
  test('same school has separate favorites in each college league', () {
    final options = favoriteTeamOptions([
      college(League.ncaaf),
      college(League.ncaam),
      college(League.ncaaw),
    ], []);
    final duke = options
        .where((o) => o.team.name == 'Duke Blue Devils')
        .toList();
    expect(duke.map((o) => o.team.id).toSet(), {
      'ncaaf:150',
      'ncaam:150',
      'ncaaw:150',
    });
    expect(
      duke.every((o) => o.logoUrl == 'https://example.com/duke.png'),
      isTrue,
    );
  });
  test(
    'NFL favorites retain their old IDs and off-schedule saved teams remain',
    () {
      final saved = FavoriteTeam(
        league: 'ncaaw',
        teamId: '999',
        name: 'Saved school',
      );
      final options = favoriteTeamOptions([], [saved]);
      expect(options.where((o) => o.team.id == 'nfl:buf'), hasLength(1));
      expect(options.where((o) => o.team == saved), hasLength(1));
      final duplicated = favoriteTeamOptions([
        college(League.ncaam),
        college(League.ncaam),
      ], []);
      expect(duplicated.where((o) => o.team.id == 'ncaam:150'), hasLength(1));
    },
  );
  test('team looks do not overwrite the same school across leagues', () {
    TeamLooks.clear();
    demoState(
      stateJson(
        games: [
          {
            ...nflGameJson(),
            'home': 'Duke Blue Devils',
            'league': 'ncaam',
            'homeAbbreviation': 'DUKE',
            'homeColor': '#112233',
          },
          {
            ...nflGameJson(),
            'home': 'Duke Blue Devils',
            'league': 'ncaaw',
            'homeAbbreviation': 'DUKE',
            'homeColor': '#445566',
          },
        ],
      ),
    );
    expect(
      TeamLooks.of('Duke Blue Devils', league: League.ncaam).color,
      isNot(TeamLooks.of('Duke Blue Devils', league: League.ncaaw).color),
    );
    TeamLooks.clear();
  });
  test('favorite games match either side and never cross college leagues', () {
    final men = college(League.ncaam);
    final women = college(League.ncaaw);
    final duke = FavoriteTeam(
      league: 'ncaam',
      teamId: '150',
      name: 'Duke Blue Devils',
    );
    final unc = FavoriteTeam(
      league: 'ncaam',
      teamId: '153',
      name: 'North Carolina Tar Heels',
    );
    expect(isFavoriteGame(men, [duke]), isTrue);
    expect(isFavoriteGame(men, [unc]), isTrue);
    expect(isFavoriteGame(women, [duke, unc]), isFalse);
    expect(isFavoriteGame(men, []), isFalse);
  });
}
