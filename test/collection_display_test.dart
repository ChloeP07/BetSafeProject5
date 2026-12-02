import 'package:betsafeproject5/screens/collection_screen.dart';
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
}
