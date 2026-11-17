import 'package:betsafeproject5/models/favorite_team.dart';
import 'package:betsafeproject5/screens/favorite_teams_screen.dart';
import 'package:betsafeproject5/services/favorite_teams_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

class ScreenStore implements FavoriteTeamsStore {
  List<FavoriteTeam> teams = [];
  bool failLoad = false;
  bool failSave = false;

  @override
  Future<List<FavoriteTeam>> load() async {
    if (failLoad) throw StateError('Unavailable');
    return List.of(teams);
  }

  @override
  Future<List<FavoriteTeam>> add(FavoriteTeam team) async {
    if (failSave) throw StateError('Unavailable');
    teams = [...teams.where((item) => item != team), team];
    return List.of(teams);
  }

  @override
  Future<List<FavoriteTeam>> remove(FavoriteTeam team) async {
    if (failSave) throw StateError('Unavailable');
    teams = teams.where((item) => item != team).toList();
    return List.of(teams);
  }
}

void main() {
  final star = find.byKey(const ValueKey('favorite-nfl:ari'));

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
    await tester.tap(star);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(star).isSelected, isTrue);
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
}
