/// A locally saved team preference, independent of schedules and providers.
class FavoriteTeam {
  FavoriteTeam({
    required String league,
    required String teamId,
    required String name,
  }) : league = _identifier(league, 'league'),
       teamId = _identifier(teamId, 'teamId'),
       name = name.trim() {
    if (this.name.isEmpty) {
      throw const FormatException('A favorite team needs a display name.');
    }
  }

  /// Stable league identifier such as nfl, nba, nhl, or mlb.
  final String league;

  /// Stable team identifier within the league, rather than a display name.
  /// The team directory supplies this value, for example buf for the Bills.
  final String teamId;
  final String name;

  /// League qualification keeps teams from different sports distinct.
  String get id => '$league:$teamId';

  factory FavoriteTeam.fromJson(Map<String, dynamic> json) {
    final league = json['league'];
    final teamId = json['teamId'];
    final name = json['name'];
    if (league is! String || teamId is! String || name is! String) {
      throw const FormatException('Invalid favorite team record.');
    }
    return FavoriteTeam(league: league, teamId: teamId, name: name);
  }

  Map<String, dynamic> toJson() => {
    'league': league,
    'teamId': teamId,
    'name': name,
  };

  static String _identifier(String value, String field) {
    final normalized = value.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9][a-z0-9_-]*$').hasMatch(normalized)) {
      throw FormatException('Invalid favorite team $field.');
    }
    return normalized;
  }

  @override
  bool operator ==(Object other) =>
      other is FavoriteTeam && league == other.league && teamId == other.teamId;

  @override
  int get hashCode => Object.hash(league, teamId);
}
