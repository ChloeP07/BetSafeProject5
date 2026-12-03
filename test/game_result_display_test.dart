import 'package:betsafeproject5/screens/game_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  testWidgets('missing game shows recovery message', (tester) async {
    final api = apiWith(stateJson(games: []));
    addTearDown(api.dispose);
    await api.refresh();
    await tester.pumpWidget(
      ForuiTestApp(home: GameScreen(api: api, gameId: 'demo-1')),
    );
    expect(find.text('Game details unavailable.'), findsOneWidget);
    expect(find.text('Refresh scores'), findsOneWidget);
  });

  testWidgets('pending final settlement', (tester) async {
    final api = apiWith(stateJson(games: [demoGameJson(status: 'final', homeScore: 21, awayScore: 14)], picks: [pickJson()]));
    addTearDown(api.dispose);
    await api.refresh();
    await tester.pumpWidget(
      ForuiTestApp(home: GameScreen(api: api, gameId: 'demo-1')),
    );
    expect(find.text('Awaiting settlement'), findsOneWidget);
    expect(find.text('You lost'), findsNothing);
  });

  testWidgets('final tie indicator', (tester) async {
    final api = apiWith(stateJson(games: [demoGameJson(status: 'final', homeScore: 14, awayScore: 14)], picks: []));
    addTearDown(api.dispose);
    await api.refresh();
    await tester.pumpWidget(
      ForuiTestApp(home: GameScreen(api: api, gameId: 'demo-1')),
    );
    expect(find.text('Final result: Tie'), findsOneWidget);
  });
}
