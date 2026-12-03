import 'package:betsafeproject5/screens/picks_screen.dart';
import 'package:betsafeproject5/theme.dart';
import 'package:betsafeproject5/widgets/coins.dart';
import 'package:betsafeproject5/widgets/glass.dart';
import 'package:betsafeproject5/widgets/sports_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

Future<void> pumpPicks(WidgetTester tester, List<String> statuses) async {
  tester.view.physicalSize = const Size(420, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final json = stateJson(
    games: [
      for (final (i, status) in statuses.indexed)
        demoGameJson(
          id: 'demo-$i',
          status: status == 'pending' ? 'scheduled' : 'final',
          awayScore: 14,
          homeScore: status == 'refunded'
              ? 14
              : status == 'lost'
              ? 7
              : 21,
        ),
    ],
    picks: [
      for (final (i, status) in statuses.indexed)
        pickJson(
          gameId: 'demo-$i',
          status: status,
          payout: status == 'won'
              ? 200
              : status == 'refunded'
              ? 100
              : 0,
        ),
    ],
  );
  final api = apiWith(json)..state = demoState(json);
  addTearDown(api.dispose);
  await tester.pumpWidget(
    ForuiTestApp(
      home: Scaffold(body: PicksScreen(api: api)),
    ),
  );
  await tester.pumpAndSettle();
}

/// The coin figure with this label and amount on a pick card.
Finder coinStat(String label, int amount) => find.byWidgetPredicate(
  (widget) => widget is CoinStat && widget.label == label && widget.amount == amount,
);

void main() {
  testWidgets('pick outcomes filter history and an empty filter can be reset', (
    tester,
  ) async {
    await pumpPicks(tester, ['pending', 'won']);

    Future<void> selectOutcome(String tooltip, String label) async {
      await tester.tap(find.byTooltip(tooltip));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (widget) => switch (widget) {
            CheckedPopupMenuItem<Object?>(child: Text(:final data)) =>
              data == label,
            _ => false,
          },
        ),
      );
      await tester.pumpAndSettle();
    }

    await selectOutcome('Filter picks by outcome', 'Won');
    expect(find.text('View pick'), findsOneWidget);
    expect(coinStat('Returned', 200), findsOneWidget);
    expect(coinStat('If it wins', 200), findsNothing);

    await selectOutcome('Pick outcome: Won', 'Refunded');
    expect(find.text('No picks match this outcome'), findsOneWidget);
    expect(find.text('View pick'), findsNothing);
    await tester.tap(find.text('Show all picks'));
    await tester.pumpAndSettle();
    expect(find.text('View pick'), findsNWidgets(2));
  });

  testWidgets('empty picks shows guidance', (tester) async {
    await pumpPicks(tester, []);
    expect(find.text('No picks yet'), findsOneWidget);
  });

  testWidgets('empty picks shows zero pending', (tester) async {
    await pumpPicks(tester, []);
    expect(find.text('0 pending'), findsOneWidget);
  });

  testWidgets('empty picks shows zero wins', (tester) async {
    await pumpPicks(tester, []);
    expect(find.text('0 won'), findsOneWidget);
  });

  testWidgets('pending pick shows status', (tester) async {
    await pumpPicks(tester, ['pending']);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('1 pending'), findsOneWidget);
  });

  testWidgets('winning pick shows status', (tester) async {
    await pumpPicks(tester, ['won']);
    expect(find.text('Won'), findsOneWidget);
    expect(find.text('1 won'), findsOneWidget);
  });

  testWidgets('losing pick shows status', (tester) async {
    await pumpPicks(tester, ['lost']);
    expect(find.text('Lost'), findsOneWidget);
  });

  testWidgets('refunded pick shows status', (tester) async {
    await pumpPicks(tester, ['refunded']);
    expect(find.text('Refunded'), findsOneWidget);
  });

  testWidgets('pick shows staked coins', (tester) async {
    await pumpPicks(tester, ['pending']);
    expect(coinStat('Staked', 100), findsOneWidget);
  });

  testWidgets('existing pick offers details', (tester) async {
    await pumpPicks(tester, ['pending']);
    expect(find.text('View pick'), findsOneWidget);
    expect(find.text('No picks yet'), findsNothing);
  });

  testWidgets('mixed results count pending and wins separately', (
    tester,
  ) async {
    await pumpPicks(tester, ['pending', 'won', 'lost', 'refunded']);
    expect(find.text('1 pending'), findsOneWidget);
    expect(find.text('1 won'), findsOneWidget);
    expect(find.text('View pick'), findsNWidgets(4));
  });

  testWidgets('every pick is drawn as a solid card', (tester) async {
    await pumpPicks(tester, ['pending', 'won', 'lost']);
    final solid = find.byWidgetPredicate(
      (widget) => widget is GlassPanel && widget.solid,
    );
    expect(solid, findsNWidgets(3));
  });

  testWidgets('won and lost pills are solid with readable white text', (
    tester,
  ) async {
    await pumpPicks(tester, ['won', 'lost']);
    for (final (label, fill) in [
      ('Won', BetSafeColors.green),
      ('Lost', BetSafeColors.lossInk),
    ]) {
      final pill = tester.widget<StatusPill>(
        find.widgetWithText(StatusPill, label),
      );
      expect(pill.background, fill);
      expect(pill.color, Colors.white);
      final ratio =
          (Colors.white.computeLuminance() + .05) /
          (fill.computeLuminance() + .05);
      expect(ratio, greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets('a pending pick uses the yellow highlight pill', (tester) async {
    await pumpPicks(tester, ['pending']);
    final pill = tester.widget<StatusPill>(
      find.widgetWithText(StatusPill, 'Pending'),
    );
    expect(pill.background, BetSafeColors.yellow);
    expect(pill.color, BetSafeColors.ink);
  });

  testWidgets('a win shows the coins gained on top of the stake', (
    tester,
  ) async {
    await pumpPicks(tester, ['won']);
    expect(coinStat('Staked', 100), findsOneWidget);
    expect(coinStat('Returned', 200), findsOneWidget);
    expect(find.text('+100'), findsOneWidget);
  });

  testWidgets('a pending pick shows what it could return', (tester) async {
    await pumpPicks(tester, ['pending']);
    expect(coinStat('If it wins', 200), findsOneWidget);
    expect(find.textContaining('+'), findsNothing);
  });

  testWidgets('a loss shows nothing returned', (tester) async {
    await pumpPicks(tester, ['lost']);
    expect(coinStat('Returned', 0), findsOneWidget);
  });
}
