import test from 'node:test';
import assert from 'node:assert/strict';
import { createStore, placePick, advanceDemo, snapshot } from '../src/store.js';

function finish(team, stake) {
  const store = createStore();
  const pick = placePick(store, { gameId: 'demo-1', team, stake });
  advanceDemo(store, 'demo-1');
  advanceDemo(store, 'demo-1');
  return { store, pick };
}

test('winning settlement preserves daily usage', () => {
  const { store, pick } = finish('Buffalo Bills', 250);
  assert.equal(pick.payout, 500);
  assert.equal(store.account.dailyStaked, 250);
});

test('losing settlement preserves daily usage', () => {
  const { store, pick } = finish('Kansas City Chiefs', 50);
  assert.equal(pick.status, 'lost');
  assert.equal(store.account.dailyStaked, 50);
});

