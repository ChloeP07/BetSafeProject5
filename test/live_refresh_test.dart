import 'dart:convert';

import 'package:betsafeproject5/main.dart';
import 'package:betsafeproject5/screens/game_screen.dart';
import 'package:betsafeproject5/services/betsafe_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fixtures.dart';

void main() {
  testWidgets('offline launch retries in foreground and recovers', (
    tester,
  ) async {
    var offline = true;
    var requests = 0;
    final api = BetSafeApi(
      client: MockClient((_) async {
        requests++;
        if (offline) throw http.ClientException('offline');
        return http.Response(jsonEncode(stateJson(nfl: nflOk())), 200);
      }),
    );
    addTearDown(api.dispose);
    await tester.pumpWidget(BetSafeApp(api: api));
    await tester.pumpAndSettle();
    expect(requests, 1);
    expect(find.text('Can’t connect'), findsOneWidget);
    await tester.pump(const Duration(seconds: 60));
    await tester.pumpAndSettle();
    expect(requests, 2);
    expect(api.state, isNull);
    offline = false;
    await tester.pump(const Duration(seconds: 60));
    await tester.pumpAndSettle();
    expect(requests, 3);
    expect(api.error, isNull);
    expect(find.text('All games'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 2));
    expect(requests, 3);
  });

  testWidgets('foreground refresh updates an open game from live to final', (
    tester,
  ) async {
    var requests = 0;
    final api = BetSafeApi(
      client: MockClient((_) async {
        requests++;
        return http.Response(
          jsonEncode(
            stateJson(
              nfl: nflOk(),
              games: [
                nflGameJson(
                  status: requests == 1 ? 'live' : 'final',
                  awayScore: 14,
                  homeScore: requests == 1 ? 10 : 17,
                ),
              ],
            ),
          ),
          200,
        );
      }),
    );
    addTearDown(api.dispose);
    await tester.pumpWidget(BetSafeApp(api: api));
    await tester.pumpAndSettle();
    final context = tester.element(find.text('All games'));
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(api: api, gameId: 'bdl-1'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('14 : 10'), findsOneWidget);
    await tester.pump(const Duration(seconds: 60));
    await tester.pumpAndSettle();
    expect(requests, 2);
    expect(find.text('14 : 17'), findsOneWidget);
    expect(find.text('Result'), findsOneWidget);
    expect(find.text('Last checked just now'), findsOneWidget);
    expect(find.text('4th quarter'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('polling pauses in background and resumes with one refresh', (
    tester,
  ) async {
    var requests = 0;
    final api = BetSafeApi(
      client: MockClient((_) async {
        requests++;
        return http.Response(
          jsonEncode(
            stateJson(
              nfl: nflOk(),
              games: [nflGameJson(status: 'live')],
            ),
          ),
          200,
        );
      }),
    );
    addTearDown(api.dispose);
    await tester.pumpWidget(BetSafeApp(api: api));
    await tester.pumpAndSettle();
    expect(requests, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(minutes: 3));
    expect(requests, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(requests, 2);
    await tester.pump(const Duration(seconds: 60));
    await tester.pumpAndSettle();
    expect(requests, 3);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 2));
    expect(requests, 3);
  });
  testWidgets('failed score refresh keeps cached scores and recovers', (
    tester,
  ) async {
    var fail = false;
    var homeScore = 10;
    final api = BetSafeApi(
      client: MockClient((_) async {
        if (fail) throw http.ClientException('offline');
        return http.Response(
          jsonEncode(
            stateJson(
              nfl: nflOk(),
              games: [
                nflGameJson(
                  status: 'live',
                  awayScore: 14,
                  homeScore: homeScore,
                ),
              ],
            ),
          ),
          200,
        );
      }),
    );
    addTearDown(api.dispose);
    await api.refresh();
    await tester.pumpWidget(
      ForuiTestApp(
        home: GameScreen(api: api, gameId: 'bdl-1'),
      ),
    );
    await tester.pumpAndSettle();
    fail = true;
    await tester.ensureVisible(find.text('Refresh scores'));
    await tester.tap(find.text('Refresh scores'));
    await tester.pumpAndSettle();
    expect(api.error, isNotNull);
    expect(find.text('14 : 10'), findsOneWidget);
    fail = false;
    homeScore = 17;
    await tester.tap(find.text('Refresh scores'));
    await tester.pumpAndSettle();
    expect(api.error, isNull);
    expect(find.text('14 : 17'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'a game missing from refreshed data can recover without crashing',
    (tester) async {
      var missing = false;
      final api = BetSafeApi(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode(
              stateJson(
                nfl: nflOk(),
                games: missing
                    ? []
                    : [
                        nflGameJson(
                          status: 'live',
                          awayScore: 14,
                          homeScore: 10,
                        ),
                      ],
              ),
            ),
            200,
          ),
        ),
      );
      addTearDown(api.dispose);
      await api.refresh();
      await tester.pumpWidget(
        ForuiTestApp(
          home: GameScreen(api: api, gameId: 'bdl-1'),
        ),
      );
      await tester.pumpAndSettle();
      missing = true;
      await api.refresh();
      await tester.pumpAndSettle();
      expect(find.text('Game unavailable'), findsOneWidget);
      expect(tester.takeException(), isNull);
      missing = false;
      await tester.ensureVisible(find.text('Refresh scores'));
      await tester.tap(find.text('Refresh scores'));
      await tester.pumpAndSettle();
      expect(find.text('14 : 10'), findsOneWidget);
      expect(find.text('Game unavailable'), findsNothing);
    },
  );

  testWidgets(
    'final score waits for pick settlement instead of announcing a loss',
    (tester) async {
      var settled = false;
      final api = BetSafeApi(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode(
              stateJson(
                nfl: nflOk(),
                games: [
                  nflGameJson(status: 'final', awayScore: 14, homeScore: 17),
                ],
                picks: [
                  pickJson(
                    gameId: 'bdl-1',
                    status: settled ? 'won' : 'pending',
                    payout: settled ? 200 : 0,
                  ),
                ],
              ),
            ),
            200,
          ),
        ),
      );
      addTearDown(api.dispose);
      await api.refresh();
      await tester.pumpWidget(
        ForuiTestApp(
          home: GameScreen(api: api, gameId: 'bdl-1'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Result pending'), findsOneWidget);
      expect(find.text('You lost'), findsNothing);
      settled = true;
      await api.refresh();
      await tester.pumpAndSettle();
      expect(find.text('Result pending'), findsNothing);
      expect(find.text('You won'), findsOneWidget);
    },
  );
  testWidgets(
    'provider timing refreshes on the game page and clears at final',
    (tester) async {
      var phase = 0;
      final api = BetSafeApi(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode(
              stateJson(
                nfl: nflOk(),
                games: [
                  {
                    ...nflGameJson(
                      status: phase == 2 ? 'final' : 'live',
                      awayScore: 14,
                      homeScore: 17,
                    ),
                    'statusDetail': phase == 0 ? '8:42 - 2nd' : 'Halftime',
                  },
                ],
              ),
            ),
            200,
          ),
        ),
      );
      addTearDown(api.dispose);
      await api.refresh();
      await tester.pumpWidget(
        ForuiTestApp(
          home: GameScreen(api: api, gameId: 'bdl-1'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Q2 · 8:42'), findsWidgets);
      phase = 1;
      await api.refresh();
      await tester.pumpAndSettle();
      expect(find.text('Halftime'), findsWidgets);
      expect(find.text('Q2 · 8:42'), findsNothing);
      phase = 2;
      await api.refresh();
      await tester.pumpAndSettle();
      expect(find.text('Halftime'), findsNothing);
      expect(find.text('Result'), findsOneWidget);
    },
  );
}
