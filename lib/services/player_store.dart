import 'package:shared_preferences/shared_preferences.dart';

/// Remembers which player signed in on this device, so the app opens
/// straight into their account next time.
abstract class PlayerStore {
  Future<String?> load();
  Future<void> save(String playerId);
  Future<void> clear();
}

/// Keeps the player id in the device's preferences.
class DevicePlayerStore implements PlayerStore {
  DevicePlayerStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const storageKey = 'betsafe.player_id.v1';
  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> load() => _preferences.getString(storageKey);

  @override
  Future<void> save(String playerId) =>
      _preferences.setString(storageKey, playerId);

  @override
  Future<void> clear() => _preferences.remove(storageKey);
}

/// Keeps the player id in memory only, for tests.
class MemoryPlayerStore implements PlayerStore {
  MemoryPlayerStore([this.playerId]);
  String? playerId;

  @override
  Future<String?> load() async => playerId;

  @override
  Future<void> save(String playerId) async => this.playerId = playerId;

  @override
  Future<void> clear() async => playerId = null;
}
