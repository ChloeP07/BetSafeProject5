import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the name of the player who signed in on this device, so the app
/// signs them in again at launch. The name, not the server's id, is kept
/// because the demo server forgets players when it restarts, and signing in
/// by name brings them back.
abstract class PlayerStore {
  Future<String?> load();
  Future<void> save(String name);
  Future<void> clear();
}

/// Keeps the player's name in the device's preferences.
class DevicePlayerStore implements PlayerStore {
  DevicePlayerStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const storageKey = 'betsafe.player_name.v1';
  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> load() => _preferences.getString(storageKey);

  @override
  Future<void> save(String name) => _preferences.setString(storageKey, name);

  @override
  Future<void> clear() => _preferences.remove(storageKey);
}

/// Keeps the player's name in memory only, for tests.
class MemoryPlayerStore implements PlayerStore {
  MemoryPlayerStore([this.name]);
  String? name;

  @override
  Future<String?> load() async => name;

  @override
  Future<void> save(String name) async => this.name = name;

  @override
  Future<void> clear() async => name = null;
}
