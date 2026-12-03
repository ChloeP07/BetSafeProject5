import 'package:betsafeproject5/models/demo_state.dart';
import 'package:betsafeproject5/screens/collection_screen.dart';
import 'package:betsafeproject5/widgets/collectible_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

Future<void> pumpCollection(
  WidgetTester tester,
  List<Map<String, dynamic>> cards,
) async {
  // A tall phone-width screen, so every card in the grid is built.
  tester.view.physicalSize = const Size(420, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final json = stateJson();
  json['collection'] = cards;
  final api = apiWith(json)..state = demoState(json);
  addTearDown(api.dispose);
  await tester.pumpWidget(
    ForuiTestApp(
      home: Scaffold(body: CollectionScreen(api: api)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('empty collection shows guidance', (tester) async {
    await pumpCollection(tester, []);
    expect(find.text('No cards yet'), findsOneWidget);
    expect(find.text('Win a pick to earn a team card.'), findsOneWidget);
  });

  testWidgets('empty collection reports zero cards', (tester) async {
    await pumpCollection(tester, []);
    expect(find.text('0 cards earned'), findsOneWidget);
  });

  testWidgets('single reward reports count', (tester) async {
    await pumpCollection(tester, [
      {'team': 'Buffalo Bills', 'name': 'Bills reward', 'rarity': 'rare'},
    ]);
    expect(find.text('1 cards earned'), findsOneWidget);
  });

  testWidgets('earned reward displays team', (tester) async {
    await pumpCollection(tester, [
      {'team': 'Buffalo Bills', 'name': 'Bills reward', 'rarity': 'rare'},
    ]);
    expect(find.text('Buffalo Bills'), findsOneWidget);
  });

  testWidgets('earned reward displays name', (tester) async {
    await pumpCollection(tester, [
      {'team': 'Buffalo Bills', 'name': 'Bills reward', 'rarity': 'rare'},
    ]);
    expect(find.text('Bills reward'), findsOneWidget);
  });

  testWidgets('earned reward displays rarity', (tester) async {
    await pumpCollection(tester, [
      {'team': 'Buffalo Bills', 'name': 'Bills reward', 'rarity': 'rare'},
    ]);
    expect(find.text('rare'), findsOneWidget);
  });

  testWidgets('earned reward hides empty guidance', (tester) async {
    await pumpCollection(tester, [
      {'team': 'Buffalo Bills', 'name': 'Bills reward', 'rarity': 'rare'},
    ]);
    expect(find.text('No cards yet'), findsNothing);
  });

  testWidgets('multiple rewards report total', (tester) async {
    await pumpCollection(tester, [
      {'team': 'Buffalo Bills', 'name': 'Bills reward', 'rarity': 'rare'},
      {
        'team': 'Kansas City Chiefs',
        'name': 'Chiefs reward',
        'rarity': 'common',
      },
    ]);
    expect(find.text('2 cards earned'), findsOneWidget);
  });

  testWidgets('multiple rewards retain distinct names', (tester) async {
    await pumpCollection(tester, [
      {'team': 'Buffalo Bills', 'name': 'Bills reward', 'rarity': 'rare'},
      {
        'team': 'Kansas City Chiefs',
        'name': 'Chiefs reward',
        'rarity': 'common',
      },
    ]);
    expect(find.text('Bills reward'), findsOneWidget);
    expect(find.text('Chiefs reward'), findsOneWidget);
  });

  testWidgets('multiple rewards retain distinct rarities', (tester) async {
    await pumpCollection(tester, [
      {'team': 'Buffalo Bills', 'name': 'Bills reward', 'rarity': 'rare'},
      {
        'team': 'Kansas City Chiefs',
        'name': 'Chiefs reward',
        'rarity': 'common',
      },
    ]);
    expect(find.text('rare'), findsOneWidget);
    expect(find.text('common'), findsOneWidget);
  });

  testWidgets('cards draw as rarity cards', (tester) async {
    await pumpCollection(tester, [
      {'team': 'Buffalo Bills', 'name': 'Game Day', 'rarity': 'Starter'},
      {'team': 'Chicago Bears', 'name': 'Hot Streak', 'rarity': 'Rare'},
    ]);
    expect(find.byType(CollectibleCard), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('duplicates stack into one tradeable card', (tester) async {
    await pumpCollection(tester, [
      {'team': 'Buffalo Bills', 'name': 'Game Day', 'rarity': 'Starter'},
      {'team': 'Buffalo Bills', 'name': 'Game Day', 'rarity': 'Starter'},
      {'team': 'Chicago Bears', 'name': 'Hot Streak', 'rarity': 'Rare'},
    ]);
    expect(find.text('3 cards earned'), findsOneWidget);
    expect(find.byType(CollectibleCard), findsNWidgets(2));
    expect(find.text('Tradeable ×2'), findsOneWidget);
  });

  test('stacks list the newest card first', () {
    const bills = Collectible(
      team: 'Buffalo Bills',
      name: 'Game Day',
      rarity: 'Starter',
    );
    const bears = Collectible(
      team: 'Chicago Bears',
      name: 'Hot Streak',
      rarity: 'Rare',
    );
    final stacks = cardStacks([bills, bears, bills]);
    expect(stacks.map((stack) => stack.card.team), [
      'Buffalo Bills',
      'Chicago Bears',
    ]);
    expect(stacks.first.copies, 2);
  });

  final mixed = [
    {'team': 'Buffalo Bills', 'name': 'Game Day', 'rarity': 'Starter'},
    {'team': 'Buffalo Bills', 'name': 'Game Day', 'rarity': 'Starter'},
    {'team': 'Chicago Bears', 'name': 'Hot Streak', 'rarity': 'Rare'},
  ];

  testWidgets('summary pills count teams and tradeable cards', (tester) async {
    await pumpCollection(tester, mixed);
    expect(find.text('2 teams'), findsOneWidget);
    expect(find.text('1 tradeable'), findsOneWidget);
  });

  Finder chip(String name) => find.widgetWithText(ChoiceChip, name);
  String countOn(WidgetTester tester, String name) => tester
      .widget<Text>(
        find.descendant(
          of: find.byKey(ValueKey('count-$name')),
          matching: find.byType(Text),
        ),
      )
      .data!;

  testWidgets('rarity chips show each count in its own badge', (tester) async {
    await pumpCollection(tester, mixed);
    for (final (name, count) in [
      ('All', '3'),
      ('Legendary', '0'),
      ('Epic', '0'),
      ('Rare', '1'),
      ('Starter', '2'),
    ]) {
      expect(chip(name), findsOneWidget);
      expect(countOn(tester, name), count);
    }
    expect(find.textContaining(' · '), findsNothing);
  });

  testWidgets('rarity chips read their count as words', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpCollection(tester, mixed);
    expect(find.bySemanticsLabel(RegExp('Rare, 1 card')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Starter, 2 cards')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('sections list the rarest cards first', (tester) async {
    await pumpCollection(tester, mixed);
    expect(find.text('Legendary cards'), findsNothing);
    final rare = tester.getTopLeft(find.text('Rare cards')).dy;
    final starter = tester.getTopLeft(find.text('Starter cards')).dy;
    expect(rare, lessThan(starter));
  });

  testWidgets('choosing a rarity shows only those cards', (tester) async {
    await pumpCollection(tester, mixed);
    await tester.tap(chip('Rare'));
    await tester.pumpAndSettle();
    expect(find.byType(CollectibleCard), findsOneWidget);
    expect(find.text('Hot Streak'), findsOneWidget);
    expect(find.text('Starter cards'), findsNothing);
    await tester.tap(chip('All'));
    await tester.pumpAndSettle();
    expect(find.byType(CollectibleCard), findsNWidgets(2));
  });

  testWidgets('an empty rarity says how to earn it', (tester) async {
    await pumpCollection(tester, mixed);
    await tester.tap(chip('Epic'));
    await tester.pumpAndSettle();
    expect(find.text('No Epic cards yet'), findsOneWidget);
    expect(find.text('Win a 250-coin pick.'), findsOneWidget);
    expect(find.byType(CollectibleCard), findsNothing);
  });

  testWidgets('section titles are headings', (tester) async {
    await pumpCollection(tester, mixed);
    expect(
      find.ancestor(
        of: find.text('Rare cards'),
        matching: find.byWidgetPredicate(
          (widget) => widget is Semantics && (widget.properties.header ?? false),
        ),
      ),
      findsOneWidget,
    );
  });
}
