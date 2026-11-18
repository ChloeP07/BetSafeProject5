import 'package:flutter/material.dart';

import 'demo_state.dart';
import 'leagues.dart';
import 'nfl_teams.dart';

/// How a team is drawn on its badge: its abbreviation, main color, accent
/// color and league. These are plain facts, not logos.
class TeamLook {
  const TeamLook({
    required this.code,
    required this.color,
    required this.accent,
    required this.league,
  });
  final String code;
  final Color color, accent;
  final League league;
}

/// Every team the server has sent, so a badge can be drawn from a team's
/// name alone, for example on a collection card or the confirmation sheet.
abstract final class TeamLooks {
  static final _known = <String, TeamLook>{};

  /// Records both teams of [game]. Called for every game the server sends.
  static void remember(Game game) {
    _remember(
      game.away,
      game.awayAbbreviation,
      game.awayColor,
      game.awayAccent,
      game.league,
    );
    _remember(
      game.home,
      game.homeAbbreviation,
      game.homeColor,
      game.homeAccent,
      game.league,
    );
  }

  static void _remember(
    String team,
    String code,
    Color? color,
    Color? accent,
    League league,
  ) {
    final fallback = of(team, league: league);
    _known['${league.name}:${team.trim()}'] = TeamLook(
      code: code.trim().isEmpty ? fallback.code : code.trim().toUpperCase(),
      color: color ?? fallback.color,
      accent: accent ?? fallback.accent,
      league: league,
    );
  }

  /// The look for [team]. A team the server has not sent falls back to the
  /// known NFL colors, then to a steady color picked from its name.
  static TeamLook of(String team, {League? league, String code = ''}) {
    final known = league == null
        ? _known.entries
              .where((entry) => entry.key.endsWith(':${team.trim()}'))
              .firstOrNull
              ?.value
        : _known['${league.name}:${team.trim()}'];
    if (known != null) {
      return code.trim().isEmpty
          ? known
          : TeamLook(
              code: code.trim().toUpperCase(),
              color: known.color,
              accent: known.accent,
              league: known.league,
            );
    }
    // The NFL table only for NFL teams: "Panthers" is also an NHL team.
    final nfl = league == null || league == League.nfl
        ? _nflByNickname[team.trim().split(' ').last]
        : null;
    return TeamLook(
      code: code.trim().isNotEmpty
          ? code.trim().toUpperCase()
          : nfl?.$1 ?? teamCode(team),
      color: Color(
        nfl?.$2 ?? _fallbackColors[_hash(team) % _fallbackColors.length],
      ),
      accent: const Color(0xFFF7C948),
      league: league ?? League.nfl,
    );
  }

  /// Forgets every team, for tests.
  @visibleForTesting
  static void clear() => _known.clear();

  static int _hash(String text) =>
      text.codeUnits.fold(7, (hash, unit) => (hash * 31 + unit) & 0x7fffffff);
}

/// Deep colors that keep white text readable, for teams with no known colors.
const _fallbackColors = [
  0xff1d3557,
  0xff6a040f,
  0xff2d6a4f,
  0xff3c096c,
  0xff7f4f24,
  0xff0b525b,
  0xff9d0208,
  0xff283618,
];

/// NFL colors, for feeds that send no team colors.
const _nflByNickname = {
  'Cardinals': ('ARI', 0xff97233f),
  'Falcons': ('ATL', 0xffa71930),
  'Ravens': ('BAL', 0xff241773),
  'Bills': ('BUF', 0xff00338d),
  'Panthers': ('CAR', 0xff006b91),
  'Bears': ('CHI', 0xff0b162a),
  'Bengals': ('CIN', 0xffa6360a),
  'Browns': ('CLE', 0xff311d00),
  'Cowboys': ('DAL', 0xff003594),
  'Broncos': ('DEN', 0xffa63c10),
  'Lions': ('DET', 0xff006b9a),
  'Packers': ('GB', 0xff203731),
  'Texans': ('HOU', 0xff03202f),
  'Colts': ('IND', 0xff002c5f),
  'Jaguars': ('JAX', 0xff006778),
  'Chiefs': ('KC', 0xffa8172d),
  'Raiders': ('LV', 0xff000000),
  'Chargers': ('LAC', 0xff006c96),
  'Rams': ('LAR', 0xff003594),
  'Dolphins': ('MIA', 0xff006d71),
  'Vikings': ('MIN', 0xff4f2683),
  'Patriots': ('NE', 0xff002244),
  'Saints': ('NO', 0xff5c4d35),
  'Giants': ('NYG', 0xff0b2265),
  'Jets': ('NYJ', 0xff125740),
  'Eagles': ('PHI', 0xff004c54),
  'Steelers': ('PIT', 0xff3c3014),
  '49ers': ('SF', 0xffaa0000),
  'Seahawks': ('SEA', 0xff002244),
  'Buccaneers': ('TB', 0xffb00018),
  'Titans': ('TEN', 0xff0c2340),
  'Commanders': ('WAS', 0xff5a1414),
};
