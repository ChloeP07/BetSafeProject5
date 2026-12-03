import 'package:betsafeproject5/models/demo_state.dart';
import 'package:betsafeproject5/widgets/card_unbox.dart';
import 'package:betsafeproject5/widgets/collectible_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

const _card = Collectible(
  team: 'Chicago Bears',
  name: 'Hot Streak',
  rarity: 'Rare',
  serial: 5,
  position: '3 wins in a row',
);

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(420, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ForuiTestApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showCardUnbox(context, _card),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

final _pack = find.bySemanticsLabel(RegExp('^Card pack'));

void main() {
  testWidgets('the pack starts sealed and asks for three taps', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    expect(find.text('You won a card pack!'), findsOneWidget);
    expect(find.text('Tap the pack 3 more times to open it.'), findsOneWidget);
    expect(find.byType(CollectibleCard), findsNothing);
    expect(_pack, findsOneWidget);
    semantics.dispose();
  });

  testWidgets('three taps open the pack and reveal the card', (tester) async {
    await _open(tester);
    for (final left in [2, 1]) {
      await tester.tap(find.text('BetSafe'));
      await tester.pumpAndSettle();
      expect(
        find.text('Tap the pack $left more ${left == 1 ? 'time' : 'times'} to open it.'),
        findsOneWidget,
      );
      expect(find.byType(CollectibleCard), findsNothing);
    }
    await tester.tap(find.text('BetSafe'));
    await tester.pumpAndSettle();
    expect(find.text('You unboxed a Rare card!'), findsOneWidget);
    expect(find.byType(CollectibleCard), findsOneWidget);
    expect(find.text('Hot Streak'), findsOneWidget);
  });

  testWidgets('each tap fills one progress dot', (tester) async {
    await _open(tester);
    Color? fill(int i) =>
        (tester.widget<Container>(find.byKey(ValueKey('tap-dot-$i'))).decoration!
                as BoxDecoration)
            .color;
    expect(fill(0), Colors.transparent);
    await tester.tap(find.text('BetSafe'));
    await tester.pumpAndSettle();
    expect(fill(0), isNot(Colors.transparent));
    expect(fill(1), Colors.transparent);
  });

  testWidgets('skip opens the pack at once', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Skip and open'));
    await tester.pumpAndSettle();
    expect(find.byType(CollectibleCard), findsOneWidget);
  });

  testWidgets('the done button closes the popup', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Skip and open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nice!'));
    await tester.pumpAndSettle();
    expect(find.byType(CardUnbox), findsNothing);
  });

  testWidgets('screen readers hear how many taps are left', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    expect(
      find.bySemanticsLabel('Card pack. Tap 3 more times to open.'),
      findsOneWidget,
    );
    await tester.tap(find.text('BetSafe'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Card pack. Tap 2 more times to open.'),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
