import 'package:betsafeproject5/models/demo_state.dart';
import 'package:betsafeproject5/widgets/collectible_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

Future<void> _show(WidgetTester tester, Widget card) async {
  await tester.pumpWidget(
    ForuiTestApp(
      home: Scaffold(body: Center(child: card)),
    ),
  );
  await tester.pumpAndSettle();
}

const _streak = Collectible(
  team: 'Chicago Bears',
  name: 'Hot Streak',
  rarity: 'Rare',
  serial: 17,
  position: '3 wins in a row',
);

void main() {
  testWidgets('shows the card name, team, rarity and number', (tester) async {
    await _show(tester, const CollectibleCard(card: _streak));
    expect(find.text('Hot Streak'), findsOneWidget);
    expect(find.text('Chicago Bears'), findsOneWidget);
    expect(find.text('Rare'), findsOneWidget);
    expect(find.text('#017'), findsOneWidget);
    expect(find.text('3 wins in a row'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reads as one sentence to screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await _show(tester, const CollectibleCard(card: _streak, copies: 2));
    expect(
      find.bySemanticsLabel(
        'Rare card: Hot Streak, Chicago Bears. 3 wins in a row. '
        'Card #017. You have 2, tradeable.',
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('marks duplicates as tradeable', (tester) async {
    await _show(tester, const CollectibleCard(card: _streak, copies: 3));
    expect(find.text('Tradeable ×3'), findsOneWidget);
  });

  testWidgets('a single card has no tradeable tag', (tester) async {
    await _show(tester, const CollectibleCard(card: _streak));
    expect(find.textContaining(RegExp('tradeable', caseSensitive: false)), findsNothing);
  });

  testWidgets('an older card without a number or note still draws', (
    tester,
  ) async {
    await _show(
      tester,
      const CollectibleCard(
        card: Collectible(team: 'Buffalo Bills', name: '', rarity: 'common'),
      ),
    );
    expect(find.text('Team reward'), findsOneWidget);
    expect(find.textContaining('#'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a small card fits without overflow', (tester) async {
    await _show(tester, const CollectibleCard(card: _streak, width: 160));
    expect(tester.getSize(find.byType(CollectibleCard)).width, 160);
    expect(tester.takeException(), isNull);
  });
}
