/// A locally saved team preference, independent of schedules and providers.
class FavoriteTeam {
  FavoriteTeam({
    required String league,
    required String teamId,
    required String name,
    String? abbreviation,
    String? logoUrl,
  }) : league = _identifier(league, 'league'),
       teamId = _identifier(teamId, 'teamId'),
       name = name.trim(),
       abbreviation = _optionalText(abbreviation),
       logoUrl = _optionalText(logoUrl) {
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
  final String? abbreviation, logoUrl;

  /// League qualification keeps teams from different sports distinct.
  String get id => '$league:$teamId';

  factory FavoriteTeam.fromJson(Map<String, dynamic> json) {
    final league = json['league'];
    final teamId = json['teamId'];
    final name = json['name'];
    final abbreviation = json['abbreviation'];
    final logoUrl = json['logoUrl'];
    if (league is! String || teamId is! String || name is! String) {
      throw const FormatException('Invalid favorite team record.');
    }
    if ((abbreviation != null && abbreviation is! String) ||
        (logoUrl != null && logoUrl is! String)) {
      throw const FormatException('Invalid favorite team display details.');
    }
    return FavoriteTeam(
      league: league,
      teamId: teamId,
      name: name,
      abbreviation: abbreviation as String?,
      logoUrl: logoUrl as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'league': league,
    'teamId': teamId,
    'name': name,
    if (abbreviation != null) 'abbreviation': abbreviation,
    if (logoUrl != null) 'logoUrl': logoUrl,
  };

  static String? _optionalText(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }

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
