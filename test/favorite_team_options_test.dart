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
  test('saved college badge details remain available outside the schedule', () {
    final scheduled = favoriteTeamOptions([
      college(League.ncaam),
    ], []).singleWhere((option) => option.team.id == 'ncaam:150');
    final saved = FavoriteTeam.fromJson(scheduled.team.toJson());
    expect(saved.abbreviation, 'DUKE');
    expect(saved.logoUrl, 'https://example.com/duke.png');
    final offSchedule = favoriteTeamOptions([], [
      saved,
    ]).singleWhere((option) => option.team.id == saved.id);
    expect(offSchedule.code, 'DUKE');
    expect(offSchedule.logoUrl, 'https://example.com/duke.png');
    expect(offSchedule.matchesSearch('DUKE'), isTrue);
    final missingLogo = Game.fromJson({
      ...nflGameJson(league: 'ncaam'),
      'home': 'Duke Blue Devils',
      'homeTeamId': '150',
    });
    final returned = favoriteTeamOptions(
      [missingLogo],
      [saved],
    ).singleWhere((option) => option.team.id == saved.id);
    expect(returned.logoUrl, saved.logoUrl);
    expect(returned.code, saved.abbreviation);
  });

  test(
    'favorites search tolerates spacing and word order without ignoring words',
    () {
      final option = FavoriteTeamOption(
        FavoriteTeam(league: 'nfl', teamId: 'buf', name: 'Buffalo Bills'),
        League.nfl,
        code: 'BUF',
      );
      for (final query in [
        '',
        '  ',
        'BILLS Buffalo',
        '  buffalo   bills  ',
        'buf bills',
        'Bills\tBuffalo',
      ]) {
        expect(option.matchesSearch(query), isTrue, reason: query);
      }
      for (final query in ['Buffalo Bears', 'Bills NFL', 'Detroit']) {
        expect(option.matchesSearch(query), isFalse, reason: query);
      }
      final saved = FavoriteTeamOption(option.team, League.nfl);
      expect(saved.matchesSearch('bills buffalo'), isTrue);
      expect(saved.matchesSearch('BUF bills'), isTrue);
    },
  );

  test('incomplete duplicate fixtures preserve team logo and abbreviation', () {
    final complete = college(League.ncaam);
    final incomplete = Game.fromJson({
      ...nflGameJson(),
      'league': 'ncaam',
      'home': 'Duke Blue Devils',
      'homeTeamId': '150',
      'homeAbbreviation': '',
      'homeLogoUrl': ' ',
    });
    for (final games in [
      [complete, incomplete],
      [incomplete, complete],
    ]) {
      final duke = favoriteTeamOptions(
        games,
        [],
      ).singleWhere((option) => option.team.id == 'ncaam:150');
      expect(duke.code, 'DUKE');
      expect(duke.logoUrl, 'https://example.com/duke.png');
    }
  });

  test('new nonempty fixture metadata replaces older team details', () {
    final updated = Game.fromJson({
      ...nflGameJson(),
      'league': 'ncaam',
      'home': 'Duke Blue Devils',
      'homeTeamId': '150',
      'homeAbbreviation': 'DUK',
      'homeLogoUrl': 'https://example.com/duke-new.png',
    });
    final duke = favoriteTeamOptions([
      college(League.ncaam),
      updated,
    ], []).singleWhere((option) => option.team.id == 'ncaam:150');
    expect(duke.code, 'DUK');
    expect(duke.logoUrl, 'https://example.com/duke-new.png');
  });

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
