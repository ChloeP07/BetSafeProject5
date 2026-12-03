import 'dart:async';
import 'dart:convert';

import 'package:betsafeproject5/models/favorite_team.dart';
import 'package:betsafeproject5/services/favorite_teams_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferenceState {
  final values = <String, String>{};
  bool failRead = false;
  bool failWrite = false;
  Completer<void>? writeGate;
}

class MemoryPreferences implements SharedPreferencesAsync {
  final state = PreferenceState();
  Map<String, String> get values => state.values;
  bool get failRead => state.failRead;
  set failRead(bool value) => state.failRead = value;
  bool get failWrite => state.failWrite;
  set failWrite(bool value) => state.failWrite = value;
  Completer<void>? get writeGate => state.writeGate;
  set writeGate(Completer<void>? value) => state.writeGate = value;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<String?> getString(String key) async {
    if (failRead) throw StateError('Read unavailable');
    return values[key];
  }

  @override
  Future<void> setString(String key, String value) async {
    await writeGate?.future;
    if (failWrite) throw StateError('Write unavailable');
    values[key] = value;
  }
}

FavoriteTeam bills([String name = 'Buffalo Bills']) =>
    FavoriteTeam(league: 'nfl', teamId: 'buf', name: name);
FavoriteTeam bears() =>
    FavoriteTeam(league: 'nfl', teamId: 'chi', name: 'Chicago Bears');

void main() {
  late MemoryPreferences preferences;
  late FavoriteTeamsStore store;

  setUp(() {
    preferences = MemoryPreferences();
    store = FavoriteTeamsStore(preferences: preferences);
  });

  test('updating a name preserves badge details and fresh fields replace only themselves', () async {
    await store.add(
      FavoriteTeam(
        league: 'ncaam',
        teamId: '150',
        name: 'Duke',
        abbreviation: 'DUKE',
        logoUrl: 'https://example.com/duke.png',
      ),
    );
    await store.add(
      FavoriteTeam(league: 'ncaam', teamId: '150', name: 'Duke Blue Devils'),
    );
    final renamed = (await FavoriteTeamsStore(
      preferences: preferences,
    ).load()).single;
    expect(renamed.name, 'Duke Blue Devils');
    expect(renamed.abbreviation, 'DUKE');
    expect(renamed.logoUrl, 'https://example.com/duke.png');
    await store.add(
      FavoriteTeam(
        league: 'ncaam',
        teamId: '150',
        name: renamed.name,
        abbreviation: 'DUK',
      ),
    );
    final newCode = (await store.load()).single;
    expect(newCode.abbreviation, 'DUK');
    expect(newCode.logoUrl, renamed.logoUrl);
    await store.add(
      FavoriteTeam(
        league: 'ncaam',
        teamId: '150',
        name: renamed.name,
        logoUrl: 'https://example.com/new-duke.png',
      ),
    );
    final newLogo = (await store.load()).single;
    expect(newLogo.abbreviation, 'DUK');
    expect(newLogo.logoUrl, 'https://example.com/new-duke.png');
    expect(newLogo.id, 'ncaam:150');
  });

  test('saved badge metadata survives reopening local preferences', () async {
    final team = FavoriteTeam(
      league: 'ncaam',
      teamId: '150',
      name: 'Duke Blue Devils',
      abbreviation: 'DUKE',
      logoUrl: 'https://example.com/duke.png',
    );
    await store.add(team);
    final restored = (await FavoriteTeamsStore(
      preferences: preferences,
    ).load()).single;
    expect(restored.abbreviation, 'DUKE');
    expect(restored.logoUrl, 'https://example.com/duke.png');
    expect(restored.id, 'ncaam:150');
  });

  test('missing preferences give an empty immutable list', () async {
    final teams = await store.load();
    expect(teams, isEmpty);
    expect(() => teams.add(bills()), throwsUnsupportedError);
    expect(preferences.values, isEmpty);
  });

  test('saved favorites load through a fresh store instance', () async {
    await store.add(bills());
    final reopened = FavoriteTeamsStore(preferences: preferences);
    expect(await reopened.load(), [bills()]);
    expect((await reopened.load()).single.name, 'Buffalo Bills');
  });

  test(
    'same college team persists independently across sports after removal',
    () async {
      final teams = [
        for (final league in ['ncaaf', 'ncaam', 'ncaaw'])
          FavoriteTeam(league: league, teamId: '150', name: 'Duke Blue Devils'),
      ];
      for (final team in teams) {
        await store.add(team);
      }
      final reopened = FavoriteTeamsStore(preferences: preferences);
      expect((await reopened.load()).map((team) => team.id).toSet(), {
        'ncaaf:150',
        'ncaam:150',
        'ncaaw:150',
      });
      await reopened.remove(teams[1]);
      final afterRemoval = FavoriteTeamsStore(preferences: preferences);
      expect((await afterRemoval.load()).map((team) => team.id).toSet(), {
        'ncaaf:150',
        'ncaaw:150',
      });
      await afterRemoval.add(teams[1]);
      expect((await store.load()).map((team) => team.id).toSet(), {
        'ncaaf:150',
        'ncaam:150',
        'ncaaw:150',
      });
    },
  );

  test('adding an existing ID updates its name without duplicates', () async {
    await store.add(bills());
    await store.add(bills('Bills'));
    final loaded = await store.load();
    expect(loaded, hasLength(1));
    expect(loaded.single.name, 'Bills');
  });

  test('remove keeps other teams and unrelated preferences', () async {
    preferences.values['other.setting'] = 'keep';
    await store.add(bills());
    await store.add(bears());
    await store.remove(bills());
    expect(await store.load(), [bears()]);
    await store.remove(bills());
    await store.remove(bears());
    expect(await store.load(), isEmpty);
    expect(preferences.values['other.setting'], 'keep');
  });

  test(
    'overlapping writes and reads run in order without lost edits',
    () async {
      final gate = Completer<void>();
      preferences.writeGate = gate;
      final first = store.add(bills());
      final second = store.add(bears());
      final third = store.remove(bills());
      final loaded = store.load();
      gate.complete();
      await Future.wait([first, second, third]);
      expect(await loaded, [bears()]);
    },
  );

  test(
    'corrupt records are reported and preserved when an edit is attempted',
    () async {
      for (final corrupt in [
        'not json',
        '{}',
        '[null]',
        '[{"league":"nfl"}]',
      ]) {
        preferences.values[FavoriteTeamsStore.storageKey] = corrupt;
        await expectLater(store.load(), throwsFormatException);
        await expectLater(store.add(bills()), throwsFormatException);
        expect(preferences.values[FavoriteTeamsStore.storageKey], corrupt);
      }
    },
  );

  test(
    'failed writes keep previous data and later retries can succeed',
    () async {
      await store.add(bills());
      final saved = preferences.values[FavoriteTeamsStore.storageKey];
      preferences.failWrite = true;
      await expectLater(store.add(bears()), throwsStateError);
      expect(preferences.values[FavoriteTeamsStore.storageKey], saved);
      preferences.failWrite = false;
      expect(await store.add(bears()), [bills(), bears()]);
    },
  );

  test(
    'read failure cannot overwrite data and does not poison the queue',
    () async {
      await store.add(bills());
      preferences.failRead = true;
      await expectLater(store.remove(bills()), throwsStateError);
      preferences.failRead = false;
      expect(await store.load(), [bills()]);
    },
  );

  test('duplicate saved IDs load as one favorite', () async {
    preferences.values[FavoriteTeamsStore.storageKey] = jsonEncode([
      bills().toJson(),
      bills('Bills').toJson(),
    ]);
    final loaded = await store.load();
    expect(loaded, hasLength(1));
    expect(loaded.single.name, 'Bills');
  });
}
