import 'demo_state.dart';
import 'favorite_team.dart';
import 'leagues.dart';
import 'nfl_teams.dart';

class FavoriteTeamOption {
  const FavoriteTeamOption(this.team, this.league, {this.code, this.logoUrl});
  final FavoriteTeam team;
  final League league;
  final String? code, logoUrl;
}

/// Saved teams remain manageable even after leaving the schedule window.
/// NFL keeps its existing abbreviation IDs so earlier favorites still match.
List<FavoriteTeamOption> favoriteTeamOptions(
  Iterable<Game> games,
  Iterable<FavoriteTeam> saved,
) {
  final options = <String, FavoriteTeamOption>{};
  for (final entry in nflTeamCodes.entries) {
    final team = FavoriteTeam(
      league: 'nfl',
      teamId: entry.value,
      name: entry.key,
    );
    options[team.id] = FavoriteTeamOption(team, League.nfl, code: entry.value);
  }
  for (final game in games) {
    for (final home in [false, true]) {
      final name = home ? game.home : game.away;
      final code = home ? game.homeAbbreviation : game.awayAbbreviation;
      final providerId = home ? game.homeTeamId : game.awayTeamId;
      final id = game.league == League.nfl
          ? (code.isEmpty ? teamCode(name) : code)
          : (providerId.isEmpty ? code : providerId);
      if (id.isEmpty || !RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9_-]*$').hasMatch(id)) {
        continue;
      }
      final team = FavoriteTeam(
        league: game.league.name,
        teamId: id,
        name: name,
      );
      options[team.id] = FavoriteTeamOption(
        team,
        game.league,
        code: code,
        logoUrl: home ? game.homeLogoUrl : game.awayLogoUrl,
      );
    }
  }
  for (final team in saved) {
    options.putIfAbsent(
      team.id,
      () => FavoriteTeamOption(team, League.from(team.league)),
    );
  }
  return options.values.toList()..sort((a, b) {
    final byLeague = a.league.index.compareTo(b.league.index);
    return byLeague != 0 ? byLeague : a.team.name.compareTo(b.team.name);
  });
}
