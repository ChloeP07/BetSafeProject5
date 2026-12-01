import 'package:flutter/material.dart';

/// The leagues BetSafe follows. Each game has two possible winners, which is
/// what the two-team pick screen supports, so sports with draws are left out.
enum League {
  nfl('NFL', 'Football', Icons.sports_football),
  nba('NBA', 'Basketball', Icons.sports_basketball),
  nhl('NHL', 'Hockey', Icons.sports_hockey),
  mlb('MLB', 'Baseball', Icons.sports_baseball);

  const League(this.label, this.sport, this.icon);
  final String label, sport;
  final IconData icon;

  /// The league the server named, with NFL for games from before leagues
  /// were sent.
  static League from(String? id) =>
      values.where((league) => league.name == id).firstOrNull ?? nfl;
}
