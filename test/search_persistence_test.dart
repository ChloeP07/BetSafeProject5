import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'support/fixtures.dart';

/// Today's college games: LSU, an unrelated team, and the demo game.
Map<String, dynamic> _collegeDay() {
  final now = DateTime.now();
  final tonight = DateTime(now.year, now.month, now.day, 23);
  return stateJson(
    nfl: nflOk(),
    games: [
      demoGameJson(),
      nflGameJson(
        id: 'lsu',
        league: 'ncaaf',
        away: 'LSU Tigers',
        home: 'Alabama Crimson Tide',
        kickoff: tonight,
      ),
      nflGameJson(
        id: 'duke',
        league: 'ncaaf',
        away: 'Duke Blue Devils',
        kickoff: tonight,
      ),
    ],
  );
}

String _searchText(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText)).controller.text;

Future<void> _searchLsu(WidgetTester tester) async {
  await pumpApp(tester, _collegeDay());
  await selectLeague(tester, 'Football · College football');
  await revealTeamSearch(tester);
  await tester.enterText(find.byType(FTextField), 'LSU');
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('switching to Demo games keeps the team search', (
    tester,
  ) async {
    await _searchLsu(tester);
    await tester.tap(find.byTooltip('Profile menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demo games'));
    await tester.pumpAndSettle();
    expect(_searchText(tester), 'LSU');
    expect(find.text('No demo games match your search'), findsOneWidget);
  });
}
