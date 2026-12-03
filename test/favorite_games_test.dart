import 'dart:async';
import 'dart:convert';

import 'package:betsafeproject5/models/favorite_team.dart';
import 'package:betsafeproject5/screens/games_screen.dart';
import 'package:betsafeproject5/services/betsafe_api.dart';
import 'package:betsafeproject5/services/favorite_teams_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fixtures.dart';

class FilterStore implements FavoriteTeamsStore {
  List<FavoriteTeam> teams = [];
  bool fail = false;
  Completer<void>? loadGate;
  int loadCalls = 0;
  @override
  Future<List<FavoriteTeam>> load() async {
    loadCalls++;
    await loadGate?.future;
    if (fail) throw StateError('Unavailable');
    return List.of(teams);
  }

  @override
  Future<List<FavoriteTeam>> add(FavoriteTeam team) async =>
      teams = [...teams, team];
  @override
  Future<List<FavoriteTeam>> remove(FavoriteTeam team) async =>
      teams = teams.where((t) => t != team).toList();
}

Future<void> setup(WidgetTester tester, FilterStore store) async {
  final api = BetSafeApi(
    client: MockClient(
      (_) async => http.Response(
        jsonEncode(
          stateJson(
            games: [
              demoGameJson(),
              demoGameJson(
                id: 'demo-2',
                away: 'Dallas Cowboys',
                home: 'Philadelphia Eagles',
              ),
            ],
          ),
        ),
        200,
      ),
    ),
  );
  addTearDown(api.dispose);
  addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
  await api.refresh();
  await tester.pumpWidget(
    ForuiTestApp(
      home: Scaffold(
        body: GamesScreen(api: api, favoritesStore: store),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final fails in [false, true]) {
    testWidgets(
      'leaving Games during favorite filtering is safe with failure=$fails',
      (tester) async {
        final gate = Completer<void>();
        final store = FilterStore()
          ..loadGate = gate
          ..fail = fails
          ..teams = [
            FavoriteTeam(league: 'nfl', teamId: 'buf', name: 'Buffalo Bills'),
          ];
        await setup(tester, store);
        await tester.tap(find.text('My teams'));
        await tester.pump();
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        gate.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Couldn’t load favorites. Try again.'), findsNothing);
        expect(store.teams.single.id, 'nfl:buf');
        expect(store.loadCalls, 1);
        store.fail = false;
        await setup(tester, store);
        expect(find.text('2 games'), findsOneWidget);
        await tester.tap(find.text('My teams'));
        await tester.pumpAndSettle();
        expect(find.text('1 game'), findsOneWidget);
        expect(find.text('Bills'), findsOneWidget);
        expect(find.text('Cowboys'), findsNothing);
        expect(store.loadCalls, 2);
        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'team search and favorites remain independent when clearing filters',
    (tester) async {
      final store = FilterStore()
        ..teams = [
          FavoriteTeam(league: 'nfl', teamId: 'buf', name: 'Buffalo Bills'),
        ];
      await setup(tester, store);
      await revealTeamSearch(tester);
      await tester.enterText(find.byType(FTextField), 'Cowboys');
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Text && widget.data == 'Cowboys',
        ),
        findsOneWidget,
      );
      expect(find.text('Bills'), findsNothing);
      await tester.tap(find.text('My teams'));
      await tester.pumpAndSettle();
      expect(find.text('No demo games match your search'), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'Cowboys',
      );
      await tester.tap(find.text('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Bills'), findsOneWidget);
      expect(find.text('Cowboys'), findsNothing);
      expect(
        tester
            .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
            .selected,
        {true},
      );
      await tester.tap(find.text('All games'));
      await tester.pumpAndSettle();
      expect(find.text('2 games'), findsOneWidget);
      expect(store.teams.single.id, 'nfl:buf');
    },
  );

  for (final fails in [false, true]) {
    testWidgets(
      'pending favorites filter shows progress and recovers with failure=$fails',
      (tester) async {
        final gate = Completer<void>();
        final store = FilterStore()
          ..loadGate = gate
          ..fail = fails
          ..teams = [
            FavoriteTeam(league: 'nfl', teamId: 'buf', name: 'Buffalo Bills'),
          ];
        await setup(tester, store);
        await tester.tap(find.text('My teams'));
        await tester.pump();
        final progress = find.byType(LinearProgressIndicator);
        expect(progress, findsOneWidget);
        expect(
          tester.widget<LinearProgressIndicator>(progress).semanticsLabel,
          'Loading your teams',
        );
        expect(
          tester
              .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
              .onSelectionChanged,
          isNull,
        );
        await tester.tap(find.text('My teams'));
        await tester.pump();
        expect(store.loadCalls, 1);
        gate.complete();
        await tester.pumpAndSettle();
        expect(progress, findsNothing);
        final control = tester.widget<SegmentedButton<bool>>(
          find.byType(SegmentedButton<bool>),
        );
        expect(control.onSelectionChanged, isNotNull);
        expect(control.selected, {!fails});
        expect(find.text(fails ? '2 games' : '1 game'), findsOneWidget);
      },
    );
  }

  testWidgets('favorite filter matches either side and can restore all games', (
    tester,
  ) async {
    final store = FilterStore()
      ..teams = [
        FavoriteTeam(league: 'nfl', teamId: 'buf', name: 'Buffalo Bills'),
      ];
    await setup(tester, store);
    await tester.tap(find.text('My teams'));
    await tester.pumpAndSettle();
    expect(find.text('1 game'), findsOneWidget);
    expect(find.text('Bills'), findsOneWidget);
    expect(find.text('Cowboys'), findsNothing);
    await tester.tap(find.text('All games'));
    await tester.pumpAndSettle();
    expect(find.text('2 games'), findsOneWidget);
  });
  testWidgets('empty favorites explain how to get back to all games', (
    tester,
  ) async {
    await setup(tester, FilterStore());
    await tester.tap(find.text('My teams'));
    await tester.pumpAndSettle();
    expect(find.text('No saved teams yet'), findsOneWidget);
    await tester.ensureVisible(find.text('All games'));
    await tester.tap(find.text('All games'));
    await tester.pumpAndSettle();
    expect(find.text('2 games'), findsOneWidget);
  });
  testWidgets('storage failures leave the full game list available for retry', (
    tester,
  ) async {
    final store = FilterStore()..fail = true;
    await setup(tester, store);
    await tester.tap(find.text('My teams'));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t load favorites. Try again.'), findsOneWidget);
    expect(find.text('2 games'), findsOneWidget);
    expect(
      tester
          .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
          .selected,
      {false},
    );
    store.fail = false;
    await tester.tap(find.text('My teams'));
    await tester.pumpAndSettle();
    expect(find.text('No saved teams yet'), findsOneWidget);
  });
  testWidgets('removing a team updates the active filter when returning', (
    tester,
  ) async {
    final store = FilterStore()
      ..teams = [
        FavoriteTeam(league: 'nfl', teamId: 'buf', name: 'Buffalo Bills'),
      ];
    await setup(tester, store);
    await tester.tap(find.text('My teams'));
    await tester.pumpAndSettle();
    await openFavorites(tester);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Buffalo');
    await tester.pumpAndSettle();
    final remove = find.byTooltip('Remove Buffalo Bills from favorites');
    await tester.ensureVisible(remove);
    await tester.tap(remove);
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('Your teams'))).pop();
    await tester.pumpAndSettle();
    expect(store.teams, isEmpty);
    expect(find.text('No saved teams yet'), findsOneWidget);
  });

  testWidgets(
    'failed reload preserves the active filter and permits recovery',
    (tester) async {
      final store = FilterStore()
        ..teams = [
          FavoriteTeam(league: 'nfl', teamId: 'buf', name: 'Buffalo Bills'),
        ];
      await setup(tester, store);
      await tester.tap(find.text('My teams'));
      await tester.pumpAndSettle();
      await openFavorites(tester);
      await tester.pumpAndSettle();
      store.fail = true;
      Navigator.of(tester.element(find.text('Your teams'))).pop();
      await tester.pumpAndSettle();
      expect(find.text('Couldn’t load favorites. Try again.'), findsOneWidget);
      expect(find.text('Bills'), findsOneWidget);
      expect(find.text('Cowboys'), findsNothing);
      expect(
        tester
            .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
            .selected,
        {true},
      );
      store.fail = false;
      store.teams = [];
      await openFavorites(tester);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('Your teams'))).pop();
      await tester.pumpAndSettle();
      expect(find.text('No saved teams yet'), findsOneWidget);
      await tester.tap(find.text('All games'));
      await tester.pumpAndSettle();
      expect(find.text('2 games'), findsOneWidget);
    },
  );
}
