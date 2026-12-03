import 'package:betsafeproject5/models/favorite_team.dart';
import 'package:betsafeproject5/screens/favorite_teams_screen.dart';
import 'package:betsafeproject5/screens/games_screen.dart';
import 'package:betsafeproject5/services/favorite_teams_store.dart';
import 'package:betsafeproject5/widgets/coins.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

Future<void> _openPanel(WidgetTester tester) async {
  await pumpApp(tester, stateJson());
  await tester.tap(find.byTooltip('Profile menu'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the avatar opens a side panel with the player and coins', (
    tester,
  ) async {
    await _openPanel(tester);
    expect(find.byTooltip('Close menu'), findsOneWidget);
    expect(find.byType(PopupMenuItem<String>), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is CoinStat && widget.label == 'Balance',
      ),
      findsOneWidget,
    );
    expect(find.text('500 coins left to stake today'), findsOneWidget);
  });

  testWidgets('the panel slides in from the left edge', (tester) async {
    await _openPanel(tester);
    final panel = tester.getRect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Material &&
            widget.borderRadius ==
                const BorderRadius.horizontal(right: Radius.circular(28)),
      ),
    );
    expect(panel.left, 0);
    expect(panel.width, lessThan(420));
  });

  testWidgets('the close button closes the panel', (tester) async {
    await _openPanel(tester);
    await tester.tap(find.byTooltip('Close menu'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Close menu'), findsNothing);
  });

  testWidgets('Demo games in the panel switches the list and closes it', (
    tester,
  ) async {
    await _openPanel(tester);
    await tester.tap(find.widgetWithText(ListTile, 'Demo games'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Close menu'), findsNothing);
    expect(gameCard(), findsWidgets);
  });

  testWidgets('Favorite teams in the panel opens that screen', (tester) async {
    tester.view.physicalSize = const Size(420, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = apiWith(stateJson());
    addTearDown(api.dispose);
    await api.refresh();
    await tester.pumpWidget(
      ForuiTestApp(
        home: Scaffold(
          body: GamesScreen(api: api, favoritesStore: _NoFavorites()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Profile menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Favorite teams'));
    await tester.pumpAndSettle();
    expect(find.byType(FavoriteTeamsScreen), findsOneWidget);
  });
}

/// Saved favorites kept in memory, so the test needs no device storage.
class _NoFavorites implements FavoriteTeamsStore {
  final teams = <FavoriteTeam>[];

  @override
  Future<List<FavoriteTeam>> load() async => List.of(teams);

  @override
  Future<List<FavoriteTeam>> add(FavoriteTeam team) async =>
      List.of(teams..add(team));

  @override
  Future<List<FavoriteTeam>> remove(FavoriteTeam team) async =>
      List.of(teams..remove(team));
}
