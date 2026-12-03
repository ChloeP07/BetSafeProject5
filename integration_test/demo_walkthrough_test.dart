// Drives the real app through BetSafe's main flow at a watchable pace, for
// the demo video and as an end-to-end check against a running server.
//
// Needs the local server with a second player, Chloe, who owns at least one
// card. scripts/record-demo.sh sets that up, records the simulator and adds
// the voiceover. Each scene prints "DEMO_SCENE <n> <epoch ms>" so the
// narration can be lined up with the recording, and lasts at least as long
// as its line in DEMO_HOLDS (comma-separated milliseconds).
import 'dart:async';

import 'package:betsafeproject5/main.dart';
import 'package:betsafeproject5/services/player_store.dart';
import 'package:betsafeproject5/widgets/collectible_card.dart';
import 'package:betsafeproject5/widgets/team_option_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _holds = String.fromEnvironment('DEMO_HOLDS');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Draw every frame, so animations play on screen as they would for a person.
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('demo walkthrough: sign in, win, unbox, collect and trade', (
    tester,
  ) async {
    final holds = _holds.isEmpty
        ? <int>[]
        : _holds.split(',').map(int.parse).toList();

    /// Lets real time pass while frames keep drawing.
    Future<void> wait(int ms) async {
      final end = DateTime.now().add(Duration(milliseconds: ms));
      while (DateTime.now().isBefore(end)) {
        await Future<void>.delayed(const Duration(milliseconds: 16));
        await tester.pump();
      }
    }

    Future<void> waitFor(Finder finder, {int timeoutMs = 20000}) async {
      final end = DateTime.now().add(Duration(milliseconds: timeoutMs));
      while (finder.evaluate().isEmpty) {
        if (DateTime.now().isAfter(end)) {
          fail('Timed out waiting for $finder');
        }
        await wait(100);
      }
    }

    Future<void> tap(Finder finder, {int pause = 700}) async {
      await waitFor(finder);
      await tester.ensureVisible(finder.first);
      await wait(250);
      await tester.tap(finder.first);
      await wait(pause);
    }

    Future<void> type(String text) async {
      for (var i = 1; i <= text.length; i++) {
        await tester.enterText(find.byType(TextField), text.substring(0, i));
        await wait(140);
      }
      await wait(400);
    }

    var scene = 0;
    var sceneStart = DateTime.now();
    void beginScene() {
      scene++;
      sceneStart = DateTime.now();
      debugPrint('DEMO_SCENE $scene ${sceneStart.millisecondsSinceEpoch}');
    }

    /// Waits out the rest of this scene's narration, plus a short breath.
    Future<void> finishScene() async {
      final hold = scene <= holds.length ? holds[scene - 1] : 2500;
      final left = hold - DateTime.now().difference(sceneStart).inMilliseconds;
      if (left > 0) await wait(left);
    }

    Finder gameCard(String away, String home) => find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          (widget.properties.label?.startsWith('$away at $home.') ?? false),
    );
    final pickableCards = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith('pick-card-'),
    );
    void back() => tester.state<NavigatorState>(find.byType(Navigator).first).pop();

    // Start as a new player on this device.
    await SharedPreferencesAsync().remove(DevicePlayerStore.storageKey);
    await tester.pumpWidget(const BetSafeApp());
    await waitFor(find.text('Welcome to BetSafe'));
    await wait(800);
    debugPrint('DEMO_START ${DateTime.now().millisecondsSinceEpoch}');
    // Time for a screen recorder started on DEMO_START to get going.
    await wait(3500);

    // 1. Sign in with a name.
    beginScene();
    await wait(1200);
    await type('Serene');
    await tap(find.text('Start playing'));
    await waitFor(find.byTooltip('Profile menu'));
    await finishScene();

    // 2. The Games screen.
    beginScene();
    await wait(1500);
    await tap(find.byTooltip('Profile menu'), pause: 1400);
    await finishScene();

    // 3. Make a pick on a demo game.
    beginScene();
    await tap(find.widgetWithText(ListTile, 'Demo games'), pause: 1200);
    await tap(gameCard('Kansas City Chiefs', 'Buffalo Bills'), pause: 1200);
    await tap(find.widgetWithText(TeamOptionCard, 'Buffalo Bills'), pause: 1000);
    await tap(find.text('100 coins'), pause: 900);
    await tap(find.text('Lock in pick'), pause: 1200);
    await tap(find.text('Confirm pick'), pause: 1000);
    await waitFor(find.text('Start simulation'));
    await finishScene();

    // 4. The simulation plays out.
    beginScene();
    await tap(find.text('Start simulation'), pause: 1500);
    await waitFor(find.text('Finish simulation'));
    await finishScene();

    // 5. The win: coins fall, the payout counts up, a card pack arrives.
    beginScene();
    await tap(find.text('Finish simulation'), pause: 500);
    await waitFor(find.text('You won a card pack!'));
    await finishScene();

    // 6. Three taps open the pack.
    beginScene();
    await wait(600);
    for (var i = 0; i < 3; i++) {
      await tap(find.text('BetSafe'), pause: 800);
    }
    await waitFor(find.text('Nice!'));
    await finishScene();
    await tap(find.text('Nice!'), pause: 600);

    // 7. The card is in the Collection.
    beginScene();
    await tap(find.text('Done'), pause: 800);
    await tap(find.text('Collection'), pause: 1200);
    await waitFor(find.byType(CollectibleCard));
    await finishScene();

    // 8. Offer a trade to Chloe.
    beginScene();
    await tap(find.widgetWithText(FilledButton, 'Trade'), pause: 1000);
    await tap(find.widgetWithText(ChoiceChip, 'Chloe'), pause: 900);
    await tap(pickableCards.first, pause: 800);
    await waitFor(pickableCards.at(1));
    await tester.ensureVisible(pickableCards.last);
    await tap(pickableCards.last, pause: 800);
    await tap(find.text('Send offer'), pause: 1500);
    await finishScene();

    // Switch to Chloe, who has the offer waiting.
    back();
    await wait(800);
    await tap(find.text('Games'), pause: 800);
    await tap(find.byTooltip('Profile menu'), pause: 900);
    await tap(find.text('Switch player'), pause: 900);
    await waitFor(find.text('Welcome to BetSafe'));
    await type('Chloe');
    await tap(find.text('Start playing'));
    await waitFor(find.byTooltip('Profile menu'));
    await tap(find.text('Collection'), pause: 900);
    await tap(find.widgetWithText(FilledButton, 'Trade'), pause: 800);
    await waitFor(find.text('Accept'));

    // 9. Chloe accepts, and the cards change hands.
    beginScene();
    await wait(1500);
    await tap(find.text('Accept'), pause: 1500);
    back();
    await wait(1000);
    await finishScene();

    // 10. Closing shot.
    beginScene();
    await wait(800);
    await finishScene();
    debugPrint('DEMO_END ${DateTime.now().millisecondsSinceEpoch}');
  });
}
