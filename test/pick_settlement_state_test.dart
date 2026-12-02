import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  test('pending pick preserves stake', () {
    final state = demoState(stateJson(picks: [pickJson(stake: 250)]));
    expect(state.pickFor('demo-1')?.stake, 250);
    expect(state.pickFor('demo-1')?.status, 'pending');
  });

  test('winning pick preserves payout', () {
    final state = demoState(stateJson(picks: [pickJson(status: 'won', payout: 200)]));
    expect(state.picks.single.status, 'won');
    expect(state.picks.single.payout, 200);
  });

}
