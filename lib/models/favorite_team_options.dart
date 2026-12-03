import 'demo_state.dart';
import 'favorite_team.dart';
import 'leagues.dart';
import 'nfl_teams.dart';

class FavoriteTeamOption {
  const FavoriteTeamOption(this.team, this.league, {this.code, this.logoUrl});
  final FavoriteTeam team;
  final League league;
  final String? code, logoUrl;

  /// Match every entered word against the name or abbreviation, in any order.
  bool matchesSearch(String query) {
    final words = query.toLowerCase().trim().split(RegExp(r'\s+'));
    final name = team.name.toLowerCase();
    final abbreviation = (code ?? '').toLowerCase();
    return words.every(
      (word) => name.contains(word) || abbreviation.contains(word),
    );
  }
}

FavoriteTeamOption _optionWithDetails(
  FavoriteTeam team,
  League league, {
  String? code,
  String? logoUrl,
}) {
  final enriched = FavoriteTeam(
    league: team.league,
    teamId: team.teamId,
    name: team.name,
    abbreviation: code ?? team.abbreviation,
    logoUrl: logoUrl ?? team.logoUrl,
  );
  return FavoriteTeamOption(
    enriched,
    league,
    code: enriched.abbreviation,
    logoUrl: enriched.logoUrl,
  );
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
    options[team.id] = _optionWithDetails(team, League.nfl, code: entry.value);
  }
  for (final game in games) {
    for (final home in [false, true]) {
      final team = favoriteTeamForGame(game, home: home);
      if (team == null) continue;
      final code = home ? game.homeAbbreviation : game.awayAbbreviation;
      final logoUrl = home ? game.homeLogoUrl : game.awayLogoUrl;
      final previous = options[team.id];
      options[team.id] = _optionWithDetails(
        team,
        game.league,
        code: code.isEmpty ? previous?.code : code,
        logoUrl: logoUrl == null || logoUrl.trim().isEmpty
            ? previous?.logoUrl
            : logoUrl,
      );
    }
  }
  for (final team in saved) {
    final current = options[team.id];
    options[team.id] = _optionWithDetails(
      current?.team ?? team,
      current?.league ?? League.from(team.league),
      code: current?.code ?? team.abbreviation,
      logoUrl: current?.logoUrl ?? team.logoUrl,
    );
  }
  return options.values.toList()..sort((a, b) {
    final byLeague = a.league.index.compareTo(b.league.index);
    return byLeague != 0 ? byLeague : a.team.name.compareTo(b.team.name);
  });
}

/// One identity rule shared by the favorites screen and game filtering.
FavoriteTeam? favoriteTeamForGame(Game game, {required bool home}) {
  final name = home ? game.home : game.away;
  final code = home ? game.homeAbbreviation : game.awayAbbreviation;
  final providerId = home ? game.homeTeamId : game.awayTeamId;
  final id = game.league == League.nfl
      ? (code.isEmpty ? teamCode(name) : code)
      : (providerId.isEmpty ? code : providerId);
  if (name.trim().isEmpty ||
      id.isEmpty ||
      !RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9_-]*$').hasMatch(id)) {
    return null;
  }
  return FavoriteTeam(league: game.league.name, teamId: id, name: name);
}

bool isFavoriteGame(Game game, Iterable<FavoriteTeam> favorites) =>
    favorites.contains(favoriteTeamForGame(game, home: false)) ||
    favorites.contains(favoriteTeamForGame(game, home: true));
