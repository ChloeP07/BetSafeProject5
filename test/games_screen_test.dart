import 'package:betsafeproject5/models/game_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'support/fixtures.dart';

DateTime tomorrowAt(int hour) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + 1, hour);
}

void main() {
  testWidgets('weekday availability follows team search and game status', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final now = DateTime.now();
    final otherDay = DateTime(
      now.year,
      now.month,
      now.day + (now.weekday == 1 ? 1 : -1),
      19,
    );
    await pumpApp(
      tester,
      stateJson(
        nfl: nflOk(),
        games: [
          nflGameJson(id: 'lsu-today', league: 'ncaaf', away: 'LSU Tigers'),
          nflGameJson(
            id: 'duke-today',
            league: 'ncaaf',
            away: 'Duke Blue Devils',
            status: 'live',
          ),
          nflGameJson(
            id: 'lsu-other',
            league: 'ncaaf',
            away: 'LSU Tigers',
            status: 'live',
            kickoff: otherDay,
          ),
        ],
      ),
    );
    expect(find.bySemanticsLabel(RegExp(r', today, 2 games$')), findsOneWidget);
    await revealTeamSearch(tester);
    await tester.enterText(find.byType(FTextField), 'LSU');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp(r', today, 1 game$')), findsOneWidget);
    final locale = MaterialLocalizations.of(
      tester.element(find.byKey(ValueKey('day-${otherDay.weekday}'))),
    );
    expect(
      find.bySemanticsLabel('${locale.formatFullDate(otherDay)}, 1 game'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Filter by game status'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<GameFilter>, 'Live'),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp(r', today, 0 games$')), findsOneWidget);
    expect(
      find.bySemanticsLabel('${locale.formatFullDate(otherDay)}, 1 game'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp(r', today, 1 game$')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('game status combines with team search and can be reset', (
    tester,
  ) async {
    await pumpApp(
      tester,
      stateJson(
        nfl: nflOk(),
        games: [
          nflGameJson(),
          nflGameJson(id: 'live', away: 'Detroit Lions', status: 'live'),
          nflGameJson(id: 'final', away: 'Denver Broncos', status: 'final'),
        ],
      ),
    );

    await tester.tap(find.byTooltip('Filter by game status'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<GameFilter>, 'Live'),
    );
    await tester.pumpAndSettle();
    expect(
      gameCard(away: 'Detroit Lions', home: 'Buffalo Bills'),
      findsOneWidget,
    );
    expect(
      gameCard(away: 'Kansas City Chiefs', home: 'Buffalo Bills'),
      findsNothing,
    );
    expect(
      gameCard(away: 'Denver Broncos', home: 'Buffalo Bills'),
      findsNothing,
    );

    await revealTeamSearch(tester);
    await tester.enterText(find.byType(FTextField), 'Chiefs');
    await tester.pumpAndSettle();
    expect(find.text('No games match this status'), findsOneWidget);
    expect(gameCard(), findsNothing);

    final reset = find.text('Show any status');
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(
      gameCard(away: 'Kansas City Chiefs', home: 'Buffalo Bills'),
      findsOneWidget,
    );
    expect(
      gameCard(away: 'Detroit Lions', home: 'Buffalo Bills'),
      findsNothing,
    );
  });

  testWidgets(
    'league changes keep the team query and show only matching games',
    (tester) async {
      await pumpApp(
        tester,
        stateJson(
          nfl: nflOk(),
          games: [
            nflGameJson(),
            nflGameJson(
              id: 'lsu',
              league: 'ncaaf',
              away: 'LSU Tigers',
              home: 'Alabama Crimson Tide',
            ),
            nflGameJson(id: 'duke', league: 'ncaaf', away: 'Duke Blue Devils'),
          ],
        ),
      );
      await revealTeamSearch(tester);
      await tester.enterText(find.byType(FTextField), 'LSU');
      await tester.pumpAndSettle();
      expect(gameCard(), findsOneWidget);
      await selectLeague(tester, 'Football · NFL');
      expect(gameCard(), findsNothing);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'LSU',
      );
      await selectLeague(tester, 'Football · College football');
      expect(gameCard(), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'LSU',
      );
      expect(find.text('Duke Blue Devils'), findsNothing);
      await selectLeague(tester, 'All sports');
      expect(gameCard(), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'LSU',
      );
    },
  );

  testWidgets(
    'next matching game skips unrelated teams and preserves the query',
    (tester) async {
      final now = DateTime.now();
      await pumpApp(
        tester,
        stateJson(
          nfl: nflOk(),
          games: [
            nflGameJson(
              id: 'duke',
              league: 'ncaaf',
              away: 'Duke Blue Devils',
              kickoff: tomorrowAt(12),
            ),
            {
              ...nflGameJson(
                id: 'lsu',
                league: 'ncaaf',
                away: 'Louisiana State Tigers',
                kickoff: DateTime(now.year, now.month, now.day + 2, 19),
              ),
              'awayAbbreviation': 'LSU',
            },
          ],
        ),
      );
      await selectLeague(tester, 'Football · College football');
      await revealTeamSearch(tester);
      await tester.enterText(find.byType(FTextField), 'LSU');
      await tester.pumpAndSettle();
      expect(find.textContaining('No matching games on '), findsOneWidget);
      expect(find.text('Clear search'), findsOneWidget);
      await tester.tap(find.text('View next matching College football game →'));
      await tester.pumpAndSettle();
      expect(gameCard(), findsOneWidget);
      expect(find.text('7:00 PM'), findsOneWidget);
      expect(find.text('Duke Blue Devils'), findsNothing);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'LSU',
      );
      await tester.enterText(find.byType(FTextField), 'not a team');
      await tester.pumpAndSettle();
      expect(find.textContaining('View next matching'), findsNothing);
      expect(find.text('Clear search'), findsOneWidget);
      await selectLeague(tester, 'Football · NFL');
      await tester.enterText(find.byType(FTextField), 'LSU');
      await tester.pumpAndSettle();
      expect(find.textContaining('View next matching'), findsNothing);
    },
  );

  testWidgets(
    'team search persists across weekdays, weeks and return to today',
    (tester) async {
      final now = DateTime.now();
      final tomorrow = DateTime(now.year, now.month, now.day + 1, 19);
      await pumpApp(
        tester,
        stateJson(
          nfl: nflOk(),
          games: [
            for (final date in [
              DateTime(now.year, now.month, now.day, 23),
              tomorrow,
              DateTime(now.year, now.month, now.day + 8, 19),
            ]) ...[
              nflGameJson(
                id: 'lsu-$date',
                league: 'ncaaf',
                away: 'LSU Tigers',
                home: 'Alabama Crimson Tide',
                kickoff: date,
              ),
              nflGameJson(
                id: 'other-$date',
                league: 'ncaaf',
                away: 'Duke Blue Devils',
                kickoff: date,
              ),
            ],
          ],
        ),
      );
      await selectLeague(tester, 'Football · College football');
      await revealTeamSearch(tester);
      await tester.enterText(find.byType(FTextField), 'LSU');
      await tester.pumpAndSettle();
      expect(gameCard(), findsOneWidget);
      await tester.tap(find.byTooltip('Next week'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'LSU',
      );
      await tester.tap(find.byKey(ValueKey('day-${tomorrow.weekday}')));
      await tester.pumpAndSettle();
      expect(gameCard(), findsOneWidget);
      expect(find.text('Duke Blue Devils'), findsNothing);
      await tester.tap(find.text('Back to today'));
      await tester.pumpAndSettle();
      expect(gameCard(), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('day-${tomorrow.weekday}')));
      await tester.pumpAndSettle();
      // A Sunday-to-Monday jump stays in the displayed week; either way the
      // search remains LSU instead of silently showing unrelated teams.
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'LSU',
      );
      expect(find.text('Duke Blue Devils'), findsNothing);
    },
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets('return to today has a 48-pixel target at ${scale}x text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, stateJson(nfl: nflOk(), games: [nflGameJson()]));
      await tester.tap(find.byTooltip('Next week'));
      await tester.pumpAndSettle();
      final button = find.widgetWithText(TextButton, 'Back to today');
      await tester.ensureVisible(button);
      final size = tester.getSize(button);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('This week'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('weekday accessibility describes today and league game counts', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(
      tester,
      stateJson(
        nfl: nflOk(),
        games: [
          nflGameJson(),
          nflGameJson(id: 'nba', league: 'nba'),
          demoGameJson(),
        ],
      ),
    );
    expect(find.bySemanticsLabel(RegExp(r', today, 2 games$')), findsOneWidget);
    await selectLeague(tester, 'Football · NFL');
    expect(find.bySemanticsLabel(RegExp(r', today, 1 game$')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r', 0 games$')), findsNWidgets(6));
    final tomorrow = DateTime.now().weekday % 7 + 1;
    await tester.tap(find.byKey(ValueKey('day-$tomorrow')));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp(r', today, 1 game$')), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets(
    'compact header and seven weekdays replace the crowded controls',
    (tester) async {
      await pumpApp(
        tester,
        stateJson(name: 'Sam', nfl: nflOk(), games: [nflGameJson()]),
      );
      expect(find.text('Hey, Sam'), findsOneWidget);
      expect(find.text('1,000'), findsOneWidget);
      for (var day = 1; day <= 7; day++) {
        expect(find.byKey(ValueKey('day-$day')), findsOneWidget);
      }
      expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
      expect(find.text('My teams'), findsOneWidget);
      expect(find.text('Favorite teams'), findsNothing);
      expect(find.text('Favorite games'), findsNothing);
      expect(find.byType(FTextField), findsNothing);
      expect(find.textContaining('Kickoff in'), findsNothing);
      expect(gameCard(), findsOneWidget);
    },
  );

  testWidgets(
    'empty day offers the next selected-league game and jumps to its day',
    (tester) async {
      await pumpApp(
        tester,
        stateJson(
          nfl: nflOk(),
          games: [nflGameJson(kickoff: tomorrowAt(19))],
        ),
      );
      await selectLeague(tester, 'Football · NFL');
      expect(gameCard(), findsNothing);
      expect(find.textContaining('No games on'), findsOneWidget);
      await tester.tap(find.text('View next NFL game →'));
      await tester.pumpAndSettle();
      expect(gameCard(), findsOneWidget);
      expect(find.text('7:00 PM'), findsOneWidget);
      final before = tester.takeException();
      expect(before, isNull);
    },
  );

  testWidgets(
    'all weekdays remain selectable even when empty and refresh keeps the day',
    (tester) async {
      final api = await pumpApp(
        tester,
        stateJson(
          nfl: nflOk(),
          games: [nflGameJson(kickoff: tomorrowAt(19))],
        ),
      );
      await tester.tap(find.byKey(ValueKey('day-${DateTime.now().weekday}')));
      await tester.pumpAndSettle();
      await api.refresh();
      await tester.pumpAndSettle();
      expect(gameCard(), findsNothing);
      expect(find.textContaining('No games on'), findsOneWidget);
    },
  );

  testWidgets(
    'next game stays in the chosen league and skips postponed games',
    (tester) async {
      final now = DateTime.now();
      final nextNfl = DateTime(now.year, now.month, now.day + 8, 19);
      await pumpApp(
        tester,
        stateJson(
          nfl: nflOk(),
          games: [
            nflGameJson(
              id: 'basketball',
              league: 'nba',
              kickoff: tomorrowAt(12),
            ),
            nflGameJson(
              id: 'postponed',
              status: 'postponed',
              kickoff: tomorrowAt(18),
            ),
            nflGameJson(id: 'next-nfl', kickoff: nextNfl),
            demoGameJson(),
          ],
        ),
      );
      await selectLeague(tester, 'Football · NFL');
      await tester.tap(find.text('View next NFL game →'));
      await tester.pumpAndSettle();
      expect(gameCard(), findsOneWidget);
      expect(find.text('7:00 PM'), findsOneWidget);
      expect(find.text('This week'), findsNothing);
      expect(find.text('Back to today'), findsOneWidget);
      expect(find.textContaining('View next'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'week arrows cross month boundaries and hide unavailable next-game links',
    (tester) async {
      await pumpApp(tester, stateJson(nfl: nflOk(), games: [nflGameJson()]));
      await tester.tap(find.byTooltip('Next week'));
      await tester.pumpAndSettle();
      expect(find.text('Back to today'), findsOneWidget);
      expect(gameCard(), findsNothing);
      expect(find.textContaining('View next'), findsNothing);
      await tester.tap(find.byTooltip('Previous week'));
      await tester.pumpAndSettle();
      expect(find.text('This week'), findsOneWidget);
      expect(gameCard(), findsOneWidget);
    },
  );

  testWidgets(
    'back to today returns from distant weeks without resetting league',
    (tester) async {
      await pumpApp(tester, stateJson(nfl: nflOk(), games: [nflGameJson()]));
      await selectLeague(tester, 'Football · NFL');
      for (var week = 0; week < 3; week++) {
        await tester.tap(find.byTooltip('Next week'));
        await tester.pumpAndSettle();
      }
      expect(gameCard(), findsNothing);
      await tester.tap(find.text('Back to today'));
      await tester.pumpAndSettle();
      expect(find.text('This week'), findsOneWidget);
      expect(find.text('Back to today'), findsNothing);
      expect(gameCard(), findsOneWidget);
      expect(find.text('Football · NFL'), findsOneWidget);
      final otherDay = DateTime.now().weekday == 1 ? 2 : 1;
      await tester.tap(find.byKey(ValueKey('day-$otherDay')));
      await tester.pumpAndSettle();
      expect(find.text('Back to today'), findsOneWidget);
      await tester.tap(find.text('Back to today'));
      await tester.pumpAndSettle();
      expect(gameCard(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('search is disclosed on demand and can be cleared', (
    tester,
  ) async {
    await pumpApp(
      tester,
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
    );
    await revealTeamSearch(tester);
    await tester.enterText(find.byType(FTextField), 'cowboys');
    await tester.pumpAndSettle();
    expect(gameCard(), findsOneWidget);
    expect(find.text('Cowboys'), findsOneWidget);
    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(find.byType(FTextField), findsNothing);
    expect(gameCard(), findsNWidgets(2));
  });

  testWidgets('no search matches offers a reset', (tester) async {
    await pumpApp(tester, stateJson());
    await revealTeamSearch(tester);
    await tester.enterText(find.byType(FTextField), 'not a team');
    await tester.pumpAndSettle();
    expect(find.text('No demo games match your search'), findsOneWidget);
    await tester.tap(find.text('Clear search'));
    await tester.pumpAndSettle();
    expect(gameCard(), findsOneWidget);
  });

  testWidgets('refresh preserves the active search and asks the server', (
    tester,
  ) async {
    var requests = 0;
    final api = await pumpApp(
      tester,
      stateJson(),
      onRequest: (_) => requests++,
    );
    await revealTeamSearch(tester);
    await tester.enterText(find.byType(FTextField), 'Bills');
    await tester.pumpAndSettle();
    final before = requests;
    await api.refresh();
    await tester.pumpAndSettle();
    expect(requests, before + 1);
    expect(gameCard(), findsOneWidget);
    expect(tester.widget<FTextField>(find.byType(FTextField)), isNotNull);
  });

  testWidgets('pull to refresh remains available', (tester) async {
    var requests = 0;
    await pumpApp(tester, stateJson(), onRequest: (_) => requests++);
    final before = requests;
    await tester.fling(
      find.byType(ListView).first,
      const Offset(0, 1800),
      1000,
    );
    await tester.pumpAndSettle();
    expect(requests, greaterThan(before));
  });

  testWidgets('live, upcoming, waiting and final games keep their navigation', (
    tester,
  ) async {
    await pumpApp(
      tester,
      stateJson(
        nfl: nflOk(),
        games: [
          nflGameJson(),
          nflGameJson(id: 'bdl-2', status: 'live'),
          nflGameJson(id: 'bdl-3', status: 'postponed'),
          nflGameJson(
            id: 'bdl-4',
            status: 'final',
            awayScore: 10,
            homeScore: 17,
          ),
        ],
      ),
    );
    expect(gameCard(), findsNWidgets(4));
    expect(find.text('Live now'), findsOneWidget);
    expect(find.text('Upcoming'), findsWidgets);
    expect(find.text('Finished'), findsOneWidget);
    expect(find.text('See score'), findsOneWidget);
    expect(find.text('Game ended'), findsOneWidget);
  });

  testWidgets('stale feed warns without replacing cached games', (
    tester,
  ) async {
    await pumpApp(
      tester,
      stateJson(nfl: {...nflOk(), 'stale': true}, games: [nflGameJson()]),
    );
    expect(
      find.text('Scores may be out of date. Try refreshing.'),
      findsOneWidget,
    );
    expect(gameCard(), findsOneWidget);
    await selectLeague(tester, 'Demo games');
    expect(
      find.text('Scores may be out of date. Try refreshing.'),
      findsNothing,
    );
  });

  testWidgets('profile menu contains favorites and the daily limit', (
    tester,
  ) async {
    await pumpApp(tester, stateJson(dailyLimit: 800, dailyStaked: 300));
    await tester.tap(find.byTooltip('Profile menu'));
    await tester.pumpAndSettle();
    expect(find.text('Favorite teams'), findsOneWidget);
    expect(find.text('500 coins left to stake today'), findsOneWidget);
  });
}
