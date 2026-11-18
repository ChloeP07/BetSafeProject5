import 'package:betsafeproject5/models/leagues.dart';
import 'package:betsafeproject5/models/nfl_teams.dart';
import 'package:betsafeproject5/models/team_looks.dart';
import 'package:betsafeproject5/widgets/sports_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

/// An NBA game as the server sends it, with its team colors.
Map<String, dynamic> nbaGameJson({
  String id = 'espn-nba-1',
  String status = 'scheduled',
  String? clock,
  int? awayScore,
  int? homeScore,
}) => {
  ...nflGameJson(
    id: id,
    away: 'Indiana Pacers',
    home: 'Cleveland Cavaliers',
    status: status,
    league: 'nba',
    clock: clock,
    awayScore: awayScore,
    homeScore: homeScore,
  ),
  'source': 'espn',
  'awayAbbreviation': 'IND',
  'homeAbbreviation': 'CLE',
  'awayColor': '#0c2340',
  'awayAltColor': '#ffd520',
  'homeColor': '#860038',
  'homeAltColor': '#bc945c',
};

/// Scrolls a button such as a sport or "Demo" into view, then taps it.
Future<void> tapButton(WidgetTester tester, String label) async {
  final target = find.text(label).first;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  setUp(TeamLooks.clear);

  group('games from the server', () {
    test('carry their league, clock and team colors', () {
      final game = gameFrom(
        nbaGameJson(
          status: 'live',
          clock: 'Q3 5:12',
          awayScore: 70,
          homeScore: 66,
        ),
      );
      expect(game.league, League.nba);
      expect(game.clock, 'Q3 5:12');
      expect(game.homeColor, const Color(0xFF860038));
      expect(game.awayAccent, const Color(0xFFFFD520));
      expect(game.isSimulation, isFalse);
    });

    test('older records without a league are NFL', () {
      expect(gameFrom(nflGameJson()).league, League.nfl);
      expect(gameFrom(demoGameJson()).isSimulation, isTrue);
    });

    test('a bad color is ignored rather than crashing', () {
      final game = gameFrom({...nbaGameJson(), 'homeColor': 'red'});
      expect(game.homeColor, isNull);
    });

    test('the state remembers every team’s look for badges', () {
      demoState(stateJson(games: [nbaGameJson()]));
      final look = TeamLooks.of('Cleveland Cavaliers');
      expect(look.code, 'CLE');
      expect(look.color, const Color(0xFF860038));
      expect(look.league, League.nba);
    });
  });

  test('short names keep two-word nicknames', () {
    expect(teamShortName('Boston Red Sox'), 'Red Sox');
    expect(teamShortName('Toronto Maple Leafs'), 'Maple Leafs');
    expect(teamShortName('Portland Trail Blazers'), 'Trail Blazers');
    expect(teamShortName('Buffalo Bills'), 'Bills');
  });

  group('team badges', () {
    testWidgets('keep team logos with an initials fallback', (tester) async {
      await tester.pumpWidget(
        const ForuiTestApp(
          home: Scaffold(body: TeamBadge(team: 'Seattle Seahawks')),
        ),
      );
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('SEA'), findsOneWidget);
      expect(find.bySemanticsLabel('Seattle Seahawks'), findsOneWidget);
    });

    testWidgets('identify the league for each circular badge', (tester) async {
      await tester.pumpWidget(
        ForuiTestApp(
          home: Scaffold(
            body: Row(
              children: [
                for (final league in League.values)
                  TeamBadge(team: 'Team ${league.label}', league: league),
              ],
            ),
          ),
        ),
      );
      for (final league in League.values) {
        expect(find.byKey(ValueKey('badge-${league.name}')), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });

    test('shapes differ by sport and stay inside the badge', () {
      const size = Size.square(100);
      final bounds = {
        for (final league in League.values)
          league: BadgePainter.outline(league, size).getBounds(),
      };
      for (final box in bounds.values) {
        expect((Offset.zero & size).contains(box.topLeft), isTrue);
        expect(box.right, lessThanOrEqualTo(100));
        expect(box.bottom, lessThanOrEqualTo(100));
      }
      // The shield is narrower at the top than the ball is wide.
      expect(
        BadgePainter.outline(League.nfl, size).contains(const Offset(10, 6)),
        isFalse,
      );
    });

    testWidgets('use dark letters on a light team color', (tester) async {
      demoState(
        stateJson(
          games: [
            {...nbaGameJson(), 'homeColor': '#fdb927'},
          ],
        ),
      );
      await tester.pumpWidget(
        const ForuiTestApp(
          home: Scaffold(body: TeamBadge(team: 'Cleveland Cavaliers')),
        ),
      );
      final letters = tester.widget<Text>(find.text('CLE'));
      expect(letters.style!.color!.computeLuminance(), lessThan(.2));
    });
  });

  group('the Games screen', () {
    Map<String, dynamic> mixed() => stateJson(
      nfl: nflOk(),
      games: [
        nflGameJson(
          id: 'bdl-1',
          kickoff: DateTime.now().add(const Duration(hours: 3)),
        ),
        nbaGameJson(
          id: 'espn-nba-2',
          status: 'live',
          clock: 'Q3 5:12',
          awayScore: 70,
          homeScore: 66,
        ),
        demoGameJson(),
        demoGameJson(
          id: 'demo-4',
          away: 'Boston Celtics',
          home: 'Los Angeles Lakers',
          league: 'nba',
        ),
      ],
    );

    testWidgets('offers every sport, then one at a time', (tester) async {
      await pumpApp(tester, mixed());
      for (final label in ['All sports', 'NFL', 'NBA', 'NHL', 'MLB']) {
        expect(find.text(label), findsWidgets);
      }
      expect(
        gameCard(away: 'Indiana Pacers', home: 'Cleveland Cavaliers'),
        findsOneWidget,
      );
      await tapButton(tester, 'NHL');
      expect(
        gameCard(away: 'Indiana Pacers', home: 'Cleveland Cavaliers'),
        findsNothing,
      );
      expect(find.text('No NHL games this week'), findsOneWidget);
      await tapButton(tester, 'NBA');
      expect(
        gameCard(away: 'Indiana Pacers', home: 'Cleveland Cavaliers'),
        findsOneWidget,
      );
      // The NFL game is featured only while NFL games are shown.
      expect(find.textContaining('· NFL'), findsNothing);
    });

    testWidgets('a live game shows its clock from the feed', (tester) async {
      await pumpApp(tester, mixed());
      expect(find.text('Q3 5:12'), findsOneWidget);
    });

    testWidgets('the featured game names its league', (tester) async {
      await pumpApp(tester, mixed());
      expect(find.textContaining('· NFL'), findsOneWidget);
    });

    testWidgets('the demo list follows the chosen sport', (tester) async {
      await pumpApp(tester, mixed());
      await tapButton(tester, 'Demo');
      expect(
        gameCard(away: 'Boston Celtics', home: 'Los Angeles Lakers'),
        findsOneWidget,
      );
      expect(
        gameCard(away: 'Kansas City Chiefs', home: 'Buffalo Bills'),
        findsOneWidget,
      );
      await tapButton(tester, 'NBA');
      await tapButton(tester, 'Demo');
      expect(
        gameCard(away: 'Boston Celtics', home: 'Los Angeles Lakers'),
        findsOneWidget,
      );
      expect(
        gameCard(away: 'Kansas City Chiefs', home: 'Buffalo Bills'),
        findsNothing,
      );
    });
  });
}
