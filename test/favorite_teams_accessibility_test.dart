import 'package:betsafeproject5/models/favorite_team.dart';
import 'package:betsafeproject5/screens/favorite_teams_screen.dart';
import 'package:betsafeproject5/services/favorite_teams_store.dart';
import 'package:betsafeproject5/widgets/sports_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

class _MemoryStore implements FavoriteTeamsStore {
  List<FavoriteTeam> teams = [];
  bool failLoad = false;

  @override
  Future<List<FavoriteTeam>> load() async {
    if (failLoad) throw StateError('Unavailable');
    return List.of(teams);
  }

  @override
  Future<List<FavoriteTeam>> add(FavoriteTeam team) async {
    teams = [...teams.where((item) => item != team), team];
    return List.of(teams);
  }

  @override
  Future<List<FavoriteTeam>> remove(FavoriteTeam team) async {
    teams = teams.where((item) => item != team).toList();
    return List.of(teams);
  }
}

Future<void> _open(WidgetTester tester, [_MemoryStore? store]) async {
  await tester.pumpWidget(
    ForuiTestApp(home: FavoriteTeamsScreen(store: store ?? _MemoryStore())),
  );
  await tester.pumpAndSettle();
}

/// Finds [text] inside a Semantics widget with the given flag turned on.
Finder _withSemantics(String text, bool Function(SemanticsProperties) flag) =>
    find.ancestor(
      of: find.text(text),
      matching: find.byWidgetPredicate(
        (widget) => widget is Semantics && flag(widget.properties),
      ),
    );

bool _isHeader(SemanticsProperties p) => p.header ?? false;

bool _isLiveRegion(SemanticsProperties p) => p.liveRegion ?? false;

void main() {
  testWidgets('page and league titles are announced as headings', (
    tester,
  ) async {
    await _open(tester);
    expect(_withSemantics('Your teams', _isHeader), findsOneWidget);
    expect(_withSemantics('NFL', _isHeader), findsWidgets);
  });

  testWidgets('team badges are hidden from screen readers', (tester) async {
    await _open(tester);
    expect(
      find.ancestor(
        of: find.byType(TeamBadge).first,
        matching: find.byType(ExcludeSemantics),
      ),
      findsWidgets,
    );
  });

  testWidgets('league filter has a spoken label', (tester) async {
    await _open(tester);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Filter by league',
      ),
      findsOneWidget,
    );
  });

  testWidgets('an empty search result is announced', (tester) async {
    await _open(tester);
    await tester.enterText(find.byType(TextField), 'zzz no team');
    await tester.pumpAndSettle();
    expect(
      _withSemantics('No teams match your search.', _isLiveRegion),
      findsOneWidget,
    );
  });

  testWidgets('a failed load is announced', (tester) async {
    await _open(tester, _MemoryStore()..failLoad = true);
    expect(
      _withSemantics(
        'Couldn’t load your favorite teams. Try again.',
        _isLiveRegion,
      ),
      findsOneWidget,
    );
  });

  testWidgets('search keyboard shows a search action', (tester) async {
    await _open(tester);
    expect(
      tester.widget<TextField>(find.byType(TextField)).textInputAction,
      TextInputAction.search,
    );
  });
}
