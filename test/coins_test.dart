import 'package:betsafeproject5/widgets/coins.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

Future<void> _show(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    ForuiTestApp(home: Scaffold(body: Center(child: child))),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a coin stat shows its label and amount', (tester) async {
    await _show(tester, const CoinStat(label: 'Staked', amount: 50));
    expect(find.text('Staked'), findsOneWidget);
    expect(find.text('50'), findsOneWidget);
    expect(find.byType(CoinIcon), findsOneWidget);
  });

  testWidgets('a coin stat reads as one phrase', (tester) async {
    final semantics = tester.ensureSemantics();
    await _show(
      tester,
      const CoinStat(label: 'Gained', amount: 50, prefix: '+'),
    );
    expect(find.bySemanticsLabel('Gained: +50 coins'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the coin icon is hidden from screen readers', (tester) async {
    await _show(tester, const CoinIcon());
    expect(
      find.descendant(
        of: find.byType(CoinIcon),
        matching: find.byType(ExcludeSemantics),
      ),
      findsOneWidget,
    );
  });
}
