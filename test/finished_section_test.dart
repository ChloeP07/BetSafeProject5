import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'support/fixtures.dart';

Map<String, dynamic> mixedState() => stateJson(
  games: [
    demoGameJson(id: 'demo-1'),
    demoGameJson(
      id: 'demo-2',
      away: 'Dallas Cowboys',
      home: 'Philadelphia Eagles',
      status: 'final',
      awayScore: 20,
      homeScore: 27,
    ),
    demoGameJson(
      id: 'demo-3',
      away: 'Green Bay Packers',
      home: 'Chicago Bears',
      status: 'final',
      awayScore: 20,
      homeScore: 27,
    ),
  ],
);

void main() {
  testWidgets('finished games are visible without extra filter controls', (
    tester,
  ) async {
    await pumpApp(tester, mixedState());
    expect(find.text('Finished'), findsOneWidget);
    expect(gameCard(), findsNWidgets(3));
    expect(find.text('See score'), findsNWidgets(2));
  });
  testWidgets('search finds finished games', (tester) async {
    await pumpApp(tester, mixedState());
    await revealTeamSearch(tester);
    await tester.enterText(find.byType(FTextField), 'eagles');
    await tester.pumpAndSettle();
    expect(find.text('Eagles'), findsOneWidget);
    expect(gameCard(), findsOneWidget);
    expect(find.text('See score'), findsOneWidget);
  });
  testWidgets('a refresh keeps finished games visible', (tester) async {
    final api = await pumpApp(tester, mixedState());
    await api.refresh();
    await tester.pumpAndSettle();
    expect(gameCard(), findsNWidgets(3));
    expect(find.text('See score'), findsNWidgets(2));
  });
}
