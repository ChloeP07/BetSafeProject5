import 'package:betsafeproject5/screens/game_screen.dart';
import 'package:betsafeproject5/services/win_sound.dart';
import 'package:betsafeproject5/widgets/card_unbox.dart';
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

  testWidgets('a loss has no coins or shower', (tester) async {
    await _showResult(tester, 'lost');
    expect(find.text('You lost'), findsOneWidget);
    expect(find.byType(CoinCountUp), findsNothing);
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

  /// Opens a live game with a pending pick, then has it end as a win.
  Future<SilentWinSound> winWhileWatching(
    WidgetTester tester, {
    bool withCard = true,
  }) async {
    tester.view.physicalSize = const Size(420, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sound = SilentWinSound();
    WinSound.instance = sound;
    addTearDown(() => WinSound.instance = SilentWinSound());
    final json = stateJson(
      games: [demoGameJson(status: 'live', homeScore: 14, awayScore: 7)],
      picks: [pickJson()..['id'] = 'pick-1'],
    );
    final api = apiWith(json);
    addTearDown(api.dispose);
    await api.refresh();
    await tester.pumpWidget(
      ForuiTestApp(home: GameScreen(api: api, gameId: 'demo-1')),
    );
    await tester.pumpAndSettle();
    json['games'] = [demoGameJson(status: 'final', homeScore: 21, awayScore: 14)];
    json['picks'] = [
      pickJson(status: 'won', payout: 200)..['id'] = 'pick-1',
    ];
    json['collection'] = [
      if (withCard)
        {
          'team': 'Buffalo Bills',
          'name': 'Game Day',
          'rarity': 'Starter',
          'pickId': 'pick-1',
        },
    ];
    await api.refresh();
    await tester.pumpAndSettle();
    return sound;
  }

  testWidgets('a win while watching opens the card pack', (tester) async {
    await winWhileWatching(tester);
    expect(find.byType(CardUnbox), findsOneWidget);
    expect(find.text('You won a card pack!'), findsOneWidget);
  });

  testWidgets('a win while watching plays the coin sound once', (
    tester,
  ) async {
    final sound = await winWhileWatching(tester);
    expect(sound.plays, 1);
  });

  testWidgets('opening an old win does not replay the celebration', (
    tester,
  ) async {
    final sound = SilentWinSound();
    WinSound.instance = sound;
    addTearDown(() => WinSound.instance = SilentWinSound());
    await _showResult(tester, 'won');
    expect(find.byType(CardUnbox), findsNothing);
    expect(sound.plays, 0);
  });

  testWidgets('a win with no card to show still plays the sound', (
    tester,
  ) async {
    final sound = await winWhileWatching(tester, withCard: false);
    expect(find.byType(CardUnbox), findsNothing);
    expect(sound.plays, 1);
  });
}
