import 'dart:ui';

import 'game_time.dart';
import 'leagues.dart';
import 'team_looks.dart';
import 'trading.dart';

class Game {
  const Game({
    required this.id,
    required this.home,
    required this.away,
    required this.status,
    required this.label,
    required this.homeScore,
    required this.awayScore,
    this.source = 'simulation',
    this.kickoff,
    this.awayAbbreviation = '',
    this.homeAbbreviation = '',
    this.awayLogoUrl,
    this.homeLogoUrl,
    this.statusDetail,
    this.awayTeamId = '',
    this.homeTeamId = '',
    this.league = League.nfl,
    this.clock,
    this.awayColor,
    this.awayAccent,
    this.homeColor,
    this.homeAccent,
  });
  factory Game.fromJson(Map<String, dynamic> json) => Game(
    id: json['id'] as String,
    home: json['home'] as String,
    away: json['away'] as String,
    status: json['status'] as String,
    label: json['label'] as String,
    homeScore: json['homeScore'] as int?,
    awayScore: json['awayScore'] as int?,
    source: json['source'] as String? ?? 'simulation',
    awayAbbreviation: json['awayAbbreviation'] as String? ?? '',
    homeAbbreviation: json['homeAbbreviation'] as String? ?? '',
    awayLogoUrl: json['awayLogoUrl'] as String?,
    homeLogoUrl: json['homeLogoUrl'] as String?,
    statusDetail: json['statusDetail'] as String?,
    awayTeamId: json['awayTeamId'] as String? ?? '',
    homeTeamId: json['homeTeamId'] as String? ?? '',
    league: League.from(json['league'] as String?),
    clock: json['clock'] as String?,
    awayColor: _color(json['awayColor']),
    awayAccent: _color(json['awayAltColor']),
    homeColor: _color(json['homeColor']),
    homeAccent: _color(json['homeAltColor']),
    kickoff: DateTime.tryParse(json['kickoff'] as String? ?? ''),
  );
  final String id, home, away, status, label;
  final int? homeScore, awayScore;
  final String source, awayAbbreviation, homeAbbreviation;
  final String? awayLogoUrl, homeLogoUrl;
  final String? statusDetail;
  final String awayTeamId, homeTeamId;
  final DateTime? kickoff;
  final League league;

  /// The live clock from the feed, such as "Q3 5:12" or "Top 5th".
  final String? clock;

  /// Team colors from the server, for the app's own badges.
  final Color? awayColor, awayAccent, homeColor, homeAccent;

  /// Demo games are the app's own simulations; every other game comes from a
  /// live feed.
  bool get isSimulation => source == 'simulation';
  bool get canPick =>
      status == 'scheduled' &&
      (isSimulation || (kickoff?.isAfter(DateTime.now()) ?? false));
  String get kickoffLabel =>
      kickoff == null ? label : friendlyKickoff(kickoff!);
}

/// A "#rrggbb" color from the server, or null.
Color? _color(Object? value) {
  if (value is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)) {
    return null;
  }
  return Color(0xFF000000 | int.parse(value.substring(1), radix: 16));
}

class Pick {
  const Pick({
    required this.gameId,
    required this.team,
    required this.stake,
    required this.status,
    required this.payout,
    this.id = '',
  });
  factory Pick.fromJson(Map<String, dynamic> json) => Pick(
    id: json['id'] as String? ?? '',
    gameId: json['gameId'] as String,
    team: json['team'] as String,
    stake: json['stake'] as int,
    status: json['status'] as String,
    payout: json['payout'] as int,
  );

  /// The server's id for this pick, which its reward cards point back to.
  final String id;
  final String gameId, team, status;
  final int stake, payout;
}

class Collectible {
  const Collectible({
    required this.team,
    required this.name,
    required this.rarity,
    this.serial,
    this.position = '',
    this.pickId = '',
    this.id = '',
  });
  factory Collectible.fromJson(Map<String, dynamic> json) => Collectible(
    id: json['id'] as String? ?? '',
    team: json['team'] as String,
    name: json['name'] as String,
    rarity: json['rarity'] as String,
    serial: json['serial'] as int?,
    position: json['position'] as String? ?? '',
    pickId: json['pickId'] as String? ?? '',
  );

  /// The id of the winning pick that earned this card.
  final String pickId;

  /// The server's id for this one card, used to trade it.
  final String id;
  final String team, name, rarity;

  /// The card's number in the order it was earned, if the server sent one.
  final int? serial;

  /// How the card was earned, for example "3 wins in a row".
  final String position;
}

class DemoState {
  // The account is read once as a typed map, so every field below is checked
  // instead of being looked up on an untyped value.
  DemoState.fromJson(Map<String, dynamic> json)
    : this._(json, json['account'] as Map<String, dynamic>);

  DemoState._(Map<String, dynamic> json, Map<String, dynamic> account)
    : nfl = NflStatus.fromJson(json['nfl'] as Map<String, dynamic>? ?? {}),
      playerName = account['name'] as String? ?? 'Player',
      coins = account['coins'] as int,
      dailyLimit = account['dailyLimit'] as int,
      dailyRemaining =
          (account['dailyLimit'] as int) - (account['dailyStaked'] as int),
      games = (json['games'] as List<dynamic>)
          .map((item) => Game.fromJson(item as Map<String, dynamic>))
          .toList(),
      picks = (json['picks'] as List<dynamic>)
          .map((item) => Pick.fromJson(item as Map<String, dynamic>))
          .toList(),
      collection = (json['collection'] as List<dynamic>)
          .map((item) => Collectible.fromJson(item as Map<String, dynamic>))
          .toList(),
      playerId = json['playerId'] as String? ?? 'demo',
      traders = (json['traders'] as List<dynamic>? ?? [])
          .map((item) => Trader.fromJson(item as Map<String, dynamic>))
          .toList(),
      trades = (json['trades'] as List<dynamic>? ?? [])
          .map((item) => TradeOffer.fromJson(item as Map<String, dynamic>))
          .toList() {
    // Lets a badge be drawn from a team's name alone.
    games.forEach(TeamLooks.remember);
  }
  final NflStatus nfl;
  final String playerName;
  final int coins, dailyLimit, dailyRemaining;
  final List<Game> games;
  final List<Pick> picks;
  final List<Collectible> collection;

  /// Who this state belongs to; "demo" for the shared demo player.
  final String playerId;

  /// The other players, with the cards they could trade.
  final List<Trader> traders;

  /// Open trade offers this player made or was sent.
  final List<TradeOffer> trades;

  Game? gameById(String id) {
    for (final game in games) {
      if (game.id == id) return game;
    }
    return null;
  }

  Pick? pickFor(String gameId) {
    for (final pick in picks) {
      if (pick.gameId == gameId) return pick;
    }
    return null;
  }
}

class NflStatus {
  NflStatus.fromJson(Map<String, dynamic> json)
    : configured = json['configured'] as bool? ?? false,
      stale = json['stale'] as bool? ?? false,
      fetchedAt = DateTime.tryParse(json['fetchedAt'] as String? ?? ''),
      error = json['error'] as String?;
  final bool configured, stale;
  final DateTime? fetchedAt;
  final String? error;

  /// True when a configured feed failed or its data has gone out of date.
  bool get hasProblem => configured && (stale || error != null);

  /// A short note about the live scores feed, or null when it is working
  /// normally. (The feed status keeps its original `nfl` name, but covers
  /// every league.)
  String? get description {
    if (!configured) return 'Live games are unavailable. Try Demo games.';
    if (error != null || stale) {
      return 'Scores may be out of date. Try refreshing.';
    }
    if (fetchedAt == null) return 'Checking for live games…';
    return null;
  }
}
