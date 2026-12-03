import 'package:betsafeproject5/screens/game_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  Future<void> showResult(
    WidgetTester tester,
    Map<String, dynamic> json,
  ) async {
    tester.view.physicalSize = const Size(420, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = apiWith(json);
    addTearDown(api.dispose);
    await api.refresh();
    await tester.pumpWidget(
      ForuiTestApp(home: GameScreen(api: api, gameId: 'demo-1')),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('missing game shows recovery message', (tester) async {
    await showResult(tester, stateJson(games: []));
    expect(find.text('Game unavailable'), findsOneWidget);
    expect(find.text('Refresh scores'), findsOneWidget);
  });

  testWidgets('pending final settlement', (tester) async {
    await showResult(
      tester,
      stateJson(
        games: [demoGameJson(status: 'final', homeScore: 21, awayScore: 14)],
        picks: [pickJson()],
      ),
    );
    expect(find.text('Result pending'), findsOneWidget);
    expect(find.text('You lost'), findsNothing);
    expect(find.text('Refresh settlement'), findsOneWidget);
  });

  testWidgets('final tie indicator', (tester) async {
    await showResult(
      tester,
      stateJson(
        games: [demoGameJson(status: 'final', homeScore: 14, awayScore: 14)],
      ),
    );
    expect(find.text('Final result: Tie'), findsOneWidget);
  });
}
