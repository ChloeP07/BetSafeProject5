import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/favorite_team.dart';

/// Use one store instance for the app so overlapping edits are saved in order.
/// Failed reads and writes reach the caller, allowing the screen to offer retry.
class FavoriteTeamsStore {
  FavoriteTeamsStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const storageKey = 'betsafe.favorite_teams.v1';
  final SharedPreferencesAsync _preferences;
  Future<void> _pending = Future<void>.value();

  Future<List<FavoriteTeam>> load() => _inOrder(_read);

  /// Adding an existing ID updates its display name instead of duplicating it.
  /// Missing badge details keep the last known values for that same identity.
  Future<List<FavoriteTeam>> add(FavoriteTeam team) => _inOrder(() async {
    final teams = await _read();
    final byId = {for (final existing in teams) existing.id: existing};
    final previous = byId[team.id];
    byId[team.id] = FavoriteTeam(
      league: team.league,
      teamId: team.teamId,
      name: team.name,
      abbreviation: team.abbreviation ?? previous?.abbreviation,
      logoUrl: team.logoUrl ?? previous?.logoUrl,
    );
    return _write(byId.values.toList());
  });

  Future<List<FavoriteTeam>> remove(FavoriteTeam team) => _inOrder(() async {
    final teams = await _read();
    final remaining = teams.where((item) => item.id != team.id).toList();
    if (remaining.length == teams.length) return teams;
    return _write(remaining);
  });

  Future<List<FavoriteTeam>> _read() async {
    final saved = await _preferences.getString(storageKey);
    if (saved == null) return const [];
    final decoded = jsonDecode(saved);
    if (decoded is! List) {
      throw const FormatException('Invalid saved favorite teams.');
    }
    final byId = <String, FavoriteTeam>{};
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid saved favorite team.');
      }
      final team = FavoriteTeam.fromJson(item);
      byId[team.id] = team;
    }
    return List.unmodifiable(byId.values);
  }

  Future<List<FavoriteTeam>> _write(List<FavoriteTeam> teams) async {
    final encoded = jsonEncode(teams.map((team) => team.toJson()).toList());
    await _preferences.setString(storageKey, encoded);
    return List.unmodifiable(teams);
  }

  Future<T> _inOrder<T>(Future<T> Function() operation) {
    final result = _pending.then((_) => operation());
    // Keep later operations usable after an earlier operation fails.
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }
}
