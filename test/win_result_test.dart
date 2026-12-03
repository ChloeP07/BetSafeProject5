import 'package:betsafeproject5/screens/game_screen.dart';
import 'package:betsafeproject5/widgets/coins.dart';
import 'package:betsafeproject5/widgets/glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

Future<void> _showResult(WidgetTester tester, String status) async {
  tester.view.physicalSize = const Size(420, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final api = apiWith(
    stateJson(
      games: [demoGameJson(status: 'final', homeScore: 21, awayScore: 14)],
      picks: [
        pickJson(status: status, payout: status == 'won' ? 200 : 0),
      ],
    ),
  );
  addTearDown(api.dispose);
  await api.refresh();
  await tester.pumpWidget(
    ForuiTestApp(home: GameScreen(api: api, gameId: 'demo-1')),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a win counts up the coins returned', (tester) async {
    await _showResult(tester, 'won');
    final countUp = tester.widget<CoinCountUp>(find.byType(CoinCountUp));
    expect(countUp.amount, 200);
    expect(find.text('200'), findsOneWidget);
    expect(
      find.text('coins returned, 100 more than you staked'),
      findsOneWidget,
    );
  });

  testWidgets('the win message has no em dash', (tester) async {
    await _showResult(tester, 'won');
    expect(
      find.text('You earned a team card. Find it in Collection.'),
      findsOneWidget,
    );
    expect(find.textContaining('—'), findsNothing);
  });

  testWidgets('a win adds the coin shower over the result', (tester) async {
    await _showResult(tester, 'won');
    expect(find.byType(CoinShower), findsOneWidget);
  });

  testWidgets('a loss has no coins or shower', (tester) async {
    await _showResult(tester, 'lost');
    expect(find.text('You lost'), findsOneWidget);
    expect(find.byType(CoinCountUp), findsNothing);
    expect(find.byType(CoinShower), findsNothing);
  });

  testWidgets('the result panel is a solid card', (tester) async {
    await _showResult(tester, 'won');
    expect(
      find.byWidgetPredicate((widget) => widget is GlassPanel && widget.solid),
      findsWidgets,
    );
  });

  testWidgets('the result does not repeat the winner under the score', (
    tester,
  ) async {
    await _showResult(tester, 'won');
    expect(find.textContaining('Winner:'), findsNothing);
  });
}
