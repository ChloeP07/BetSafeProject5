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
    expect(find.text('×2 · tradeable'), findsOneWidget);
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
}
