import 'package:betsafeproject5/widgets/coins.dart';
import 'package:betsafeproject5/widgets/motion.dart';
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

  testWidgets('the count-up rises from 0 to the amount', (tester) async {
    Motion.effects = true;
    addTearDown(() => Motion.effects = false);
    await tester.pumpWidget(
      const ForuiTestApp(
        home: Scaffold(body: Center(child: CoinCountUp(amount: 200))),
      ),
    );
    expect(find.text('0'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    final midway = int.parse(
      tester.widget<Text>(find.textContaining(RegExp(r'^\d+$'))).data!,
    );
    expect(midway, inExclusiveRange(0, 200));
    await tester.pumpAndSettle();
    expect(find.text('200'), findsOneWidget);
  });

  testWidgets('with reduced motion the count-up shows the amount at once', (
    tester,
  ) async {
    await _show(tester, const CoinCountUp(amount: 200));
    expect(find.text('200'), findsOneWidget);
  });

  testWidgets('screen readers hear only the final amount', (tester) async {
    final semantics = tester.ensureSemantics();
    Motion.effects = true;
    addTearDown(() => Motion.effects = false);
    await tester.pumpWidget(
      const ForuiTestApp(
        home: Scaffold(body: Center(child: CoinCountUp(amount: 200))),
      ),
    );
    expect(find.bySemanticsLabel('200 coins'), findsOneWidget);
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('the coin shower plays once and then finishes', (tester) async {
    Motion.effects = true;
    addTearDown(() => Motion.effects = false);
    await tester.pumpWidget(
      const ForuiTestApp(
        home: Scaffold(body: SizedBox(width: 300, height: 400, child: CoinShower())),
      ),
    );
    final paint = find.descendant(
      of: find.byType(CoinShower),
      matching: find.byType(CustomPaint),
    );
    expect(paint, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 900));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with reduced motion the coin shower draws nothing', (
    tester,
  ) async {
    await _show(
      tester,
      const SizedBox(width: 300, height: 400, child: CoinShower()),
    );
    expect(
      find.descendant(
        of: find.byType(CoinShower),
        matching: find.byType(CustomPaint),
      ),
      findsNothing,
    );
  });

  testWidgets('the coin shower never blocks taps', (tester) async {
    Motion.effects = true;
    addTearDown(() => Motion.effects = false);
    var taps = 0;
    await tester.pumpWidget(
      ForuiTestApp(
        home: Scaffold(
          body: Stack(
            children: [
              Center(
                child: TextButton(
                  onPressed: () => taps++,
                  child: const Text('Done'),
                ),
              ),
              const Positioned.fill(child: CoinShower()),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Done'));
    expect(taps, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('a full-screen shower clears itself away', (tester) async {
    Motion.effects = true;
    addTearDown(() => Motion.effects = false);
    await tester.pumpWidget(
      ForuiTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showCoinShower(context),
              child: const Text('Win'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Win'));
    await tester.pump();
    expect(find.byType(CoinShower), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(CoinShower), findsNothing);
  });

  testWidgets('with reduced motion no full-screen shower is added', (
    tester,
  ) async {
    await tester.pumpWidget(
      ForuiTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showCoinShower(context),
              child: const Text('Win'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Win'));
    await tester.pump();
    expect(find.byType(CoinShower), findsNothing);
  });
}
