import 'dart:async';

import 'package:betsafeproject5/models/demo_state.dart';
import 'package:betsafeproject5/models/favorite_team.dart';
import 'package:betsafeproject5/models/leagues.dart';
import 'package:betsafeproject5/screens/favorite_teams_screen.dart';
import 'package:betsafeproject5/services/favorite_teams_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

class ScreenStore implements FavoriteTeamsStore {
  List<FavoriteTeam> teams = [];
  bool failLoad = false;
  bool failSave = false;
  Completer<void>? loadGate;
  Completer<void>? saveGate;
  int saveAttempts = 0;

  @override
  Future<List<FavoriteTeam>> load() async {
    await loadGate?.future;
    if (failLoad) throw StateError('Unavailable');
    return List.of(teams);
  }

  @override
  Future<List<FavoriteTeam>> add(FavoriteTeam team) async {
    saveAttempts++;
    await saveGate?.future;
    if (failSave) throw StateError('Unavailable');
    teams = [...teams.where((item) => item != team), team];
    return List.of(teams);
  }

  @override
  Future<List<FavoriteTeam>> remove(FavoriteTeam team) async {
    saveAttempts++;
    await saveGate?.future;
    if (failSave) throw StateError('Unavailable');
    teams = teams.where((item) => item != team).toList();
    return List.of(teams);
  }
}

void main() {
  final star = find.byKey(const ValueKey('favorite-nfl:ari'));

  testWidgets(
    'delayed load does not show empty favorites or allow early edits',
    (tester) async {
      final gate = Completer<void>();
      final store = ScreenStore()
        ..loadGate = gate
        ..teams = [
          FavoriteTeam(league: 'nfl', teamId: 'ari', name: 'Arizona Cardinals'),
        ];
      await tester.pumpWidget(
        ForuiTestApp(home: FavoriteTeamsScreen(store: store)),
      );
      await tester.pump();
      expect(star, findsNothing);
      expect(find.text('No favorites yet'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .semanticsLabel,
        'Loading favorite teams',
      );
      expect(store.saveAttempts, 0);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('1 favorite saved'), findsOneWidget);
      expect(tester.widget<IconButton>(star).isSelected, isTrue);
    },
  );

  for (final fails in [false, true]) {
    testWidgets(
      'leaving during initial load is safe when completion fails=$fails',
      (tester) async {
        final gate = Completer<void>();
        final store = ScreenStore()
          ..loadGate = gate
          ..failLoad = fails
          ..teams = [
            FavoriteTeam(
              league: 'nfl',
              teamId: 'ari',
              name: 'Arizona Cardinals',
            ),
          ];
        Widget page() => ForuiTestApp(home: FavoriteTeamsScreen(store: store));
        await tester.pumpWidget(page());
        await tester.pump();
        await tester.pumpWidget(const SizedBox.shrink());
        gate.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(store.teams.single.id, 'nfl:ari');
        store.failLoad = false;
        await tester.pumpWidget(page());
        await tester.pumpAndSettle();
        expect(find.text('1 favorite saved'), findsOneWidget);
        expect(tester.widget<IconButton>(star).isSelected, isTrue);
        expect(store.saveAttempts, 0);
      },
    );
  }

  testWidgets(
    'delayed save failure releases controls and retries the same edit',
    (tester) async {
      final gate = Completer<void>();
      final store = ScreenStore()
        ..saveGate = gate
        ..failSave = true;
      await tester.pumpWidget(
        ForuiTestApp(home: FavoriteTeamsScreen(store: store)),
      );
      await tester.pumpAndSettle();
      await tester.tap(star);
      await tester.pump();
      expect(find.text('Saving favorite teams…'), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Saving favorite teams…'), findsNothing);
      expect(tester.widget<IconButton>(star).onPressed, isNotNull);
      expect(tester.widget<IconButton>(star).isSelected, isFalse);
      expect(store.teams, isEmpty);
      store.failSave = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(store.saveAttempts, 2);
      expect(store.teams.single.id, 'nfl:ari');
      expect(find.text('1 favorite saved'), findsOneWidget);
    },
  );

  for (final fails in [false, true]) {
    testWidgets('leaving during a save is safe when completion fails=$fails', (
      tester,
    ) async {
      final gate = Completer<void>();
      final store = ScreenStore()
        ..saveGate = gate
        ..failSave = fails;
      Widget page() => ForuiTestApp(home: FavoriteTeamsScreen(store: store));
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      await tester.tap(star);
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(star).isSelected, !fails);
      expect(store.teams, hasLength(fails ? 0 : 1));
      expect(find.text('Saving favorite teams…'), findsNothing);
      expect(find.text('Couldn’t save that change. Try again.'), findsNothing);
    });
  }

  testWidgets(
    'slow save shows progress and blocks duplicate edits until saved',
    (tester) async {
      final gate = Completer<void>();
      final store = ScreenStore()..saveGate = gate;
      await tester.pumpWidget(
        ForuiTestApp(home: FavoriteTeamsScreen(store: store)),
      );
      await tester.pumpAndSettle();
      await tester.tap(star);
      await tester.pump();
      expect(find.text('Saving favorite teams…'), findsOneWidget);
      expect(find.text('1 favorite saved'), findsNothing);
      expect(tester.widget<IconButton>(star).onPressed, isNull);
      expect(tester.widget<IconButton>(star).isSelected, isFalse);
      await tester.tap(star);
      await tester.pump();
      expect(store.saveAttempts, 1);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Saving favorite teams…'), findsNothing);
      expect(find.text('1 favorite saved'), findsOneWidget);
      expect(tester.widget<IconButton>(star).isSelected, isTrue);
      expect(tester.widget<IconButton>(star).onPressed, isNotNull);
      expect(store.teams, hasLength(1));
    },
  );

  testWidgets('empty league distinguishes unavailable teams from saved teams', (
    tester,
  ) async {
    final store = ScreenStore()
      ..teams = [
        FavoriteTeam(league: 'nfl', teamId: 'ari', name: 'Arizona Cardinals'),
      ];
    await tester.pumpWidget(
      ForuiTestApp(home: FavoriteTeamsScreen(store: store)),
    );
    await tester.pumpAndSettle();
    final dropdown = tester.widget<DropdownButton<League>>(
      find.byType(DropdownButton<League>),
    );
    final college = League.values.firstWhere(
      (league) => league.label == 'College men’s basketball',
    );
    dropdown.onChanged!(college);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'No College men’s basketball teams in the loaded schedule yet.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Saved only'));
    await tester.pumpAndSettle();
    expect(
      find.text('No saved teams in College men’s basketball yet.'),
      findsOneWidget,
    );
    expect(find.text('No favorites yet'), findsNothing);
    expect(store.teams.single.name, 'Arizona Cardinals');
    await tester.enterText(find.byType(TextField), 'Duke');
    await tester.pumpAndSettle();
    expect(find.text('No teams match your search.'), findsOneWidget);
  });

  testWidgets('saves stars, reloads on reopening, and removes favorites', (
    tester,
  ) async {
    final store = ScreenStore();
    Widget page() => ForuiTestApp(home: FavoriteTeamsScreen(store: store));
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(find.text('No favorites yet'), findsOneWidget);
    await tester.tap(star);
    await tester.pumpAndSettle();
    expect(store.teams.single.name, 'Arizona Cardinals');
    expect(tester.widget<IconButton>(star).isSelected, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(find.text('1 favorite saved'), findsOneWidget);
    expect(tester.widget<IconButton>(star).isSelected, isTrue);
    await tester.tap(star);
    await tester.pumpAndSettle();
    expect(store.teams, isEmpty);
    expect(tester.widget<IconButton>(star).isSelected, isFalse);
  });

  testWidgets('failed save keeps the star unchanged and allows retry', (
    tester,
  ) async {
    final store = ScreenStore()..failSave = true;
    await tester.pumpWidget(
      ForuiTestApp(home: FavoriteTeamsScreen(store: store)),
    );
    await tester.pumpAndSettle();
    await tester.tap(star);
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t save that change. Try again.'), findsOneWidget);
    expect(tester.widget<IconButton>(star).isSelected, isFalse);
    store.failSave = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(star).isSelected, isTrue);
    expect(store.teams, hasLength(1));
    expect(find.text('Couldn’t save that change. Try again.'), findsNothing);
  });

  testWidgets('retrying a failed removal removes only the intended team', (
    tester,
  ) async {
    final store = ScreenStore()
      ..teams = [
        FavoriteTeam(league: 'nfl', teamId: 'ari', name: 'Arizona Cardinals'),
        FavoriteTeam(league: 'nfl', teamId: 'buf', name: 'Buffalo Bills'),
      ]
      ..failSave = true;
    await tester.pumpWidget(
      ForuiTestApp(home: FavoriteTeamsScreen(store: store)),
    );
    await tester.pumpAndSettle();
    await tester.tap(star);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(star).isSelected, isTrue);
    expect(store.teams, hasLength(2));
    store.failSave = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(star).isSelected, isFalse);
    expect(store.teams.single.name, 'Buffalo Bills');
    expect(find.text('1 favorite saved'), findsOneWidget);
  });

  testWidgets('failed load offers retry before editing teams', (tester) async {
    final store = ScreenStore()..failLoad = true;
    await tester.pumpWidget(
      ForuiTestApp(home: FavoriteTeamsScreen(store: store)),
    );
    await tester.pumpAndSettle();
    expect(star, findsNothing);
    expect(
      find.text('Couldn’t load your favorite teams. Try again.'),
      findsOneWidget,
    );
    store.failLoad = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(star, findsOneWidget);
  });
  testWidgets('search matches cities and abbreviations and can be cleared', (
    tester,
  ) async {
    final store = ScreenStore();
    await tester.pumpWidget(
      ForuiTestApp(home: FavoriteTeamsScreen(store: store)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  bUf  ');
    await tester.pumpAndSettle();
    expect(find.text('Buffalo Bills'), findsOneWidget);
    expect(find.text('Arizona Cardinals'), findsNothing);
    await tester.enterText(find.byType(TextField), '  BILLS   buffalo  ');
    await tester.pumpAndSettle();
    expect(find.text('Buffalo Bills'), findsOneWidget);
    expect(find.text('Arizona Cardinals'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Detroit');
    await tester.pumpAndSettle();
    expect(find.text('Detroit Lions'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Arizona Cardinals'), findsOneWidget);
  });

  testWidgets('saved filter updates after removal and offers the full list', (
    tester,
  ) async {
    final store = ScreenStore()
      ..teams = [
        FavoriteTeam(league: 'nfl', teamId: 'ari', name: 'Arizona Cardinals'),
      ];
    await tester.pumpWidget(
      ForuiTestApp(home: FavoriteTeamsScreen(store: store)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved only'));
    await tester.pumpAndSettle();
    expect(find.text('Atlanta Falcons'), findsNothing);
    await tester.tap(star);
    await tester.pumpAndSettle();
    expect(
      find.text('No saved teams yet. Add a star from the full list.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Show all teams'));
    await tester.pumpAndSettle();
    expect(star, findsOneWidget);
    expect(
      tester.widget<FilterChip>(find.byType(FilterChip)).selected,
      isFalse,
    );
  });

  testWidgets(
    'unmatched search can reset both filters without changing favorites',
    (tester) async {
      final store = ScreenStore()
        ..teams = [
          FavoriteTeam(league: 'nfl', teamId: 'ari', name: 'Arizona Cardinals'),
        ];
      await tester.pumpWidget(
        ForuiTestApp(home: FavoriteTeamsScreen(store: store)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saved only'));
      await tester.enterText(find.byType(TextField), 'not a team');
      await tester.pumpAndSettle();
      expect(find.text('No teams match your search.'), findsOneWidget);
      await tester.tap(find.text('Show all teams'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(tester.widget<IconButton>(star).isSelected, isTrue);
      expect(store.teams, hasLength(1));
    },
  );
  testWidgets(
    'college favorites are grouped and the same school saves separately',
    (tester) async {
      final store = ScreenStore();
      final games = [
        for (final league in ['ncaam', 'ncaaw'])
          Game.fromJson({
            ...nflGameJson(),
            'league': league,
            'source': 'espn',
            'home': 'Duke Blue Devils',
            'away': 'North Carolina Tar Heels',
            'homeTeamId': '150',
            'awayTeamId': '153',
            'homeAbbreviation': 'DUKE',
            'awayAbbreviation': 'UNC',
          }),
      ];
      await tester.pumpWidget(
        ForuiTestApp(
          home: FavoriteTeamsScreen(store: store, games: games),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Duke');
      await tester.pumpAndSettle();
      expect(find.text('College men’s basketball'), findsOneWidget);
      expect(find.text('College women’s basketball'), findsOneWidget);
      for (final league in ['ncaam', 'ncaaw']) {
        final target = find.byKey(ValueKey('favorite-$league:150'));
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }
      expect(store.teams.map((team) => team.id).toSet(), {
        'ncaam:150',
        'ncaaw:150',
      });
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        ForuiTestApp(home: FavoriteTeamsScreen(store: store)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Duke');
      await tester.pumpAndSettle();
      expect(find.text('Duke Blue Devils'), findsNWidgets(2));
    },
  );
}
