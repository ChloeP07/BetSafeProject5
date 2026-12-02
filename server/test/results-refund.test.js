import test from 'node:test';
import assert from 'node:assert/strict';
import { createStore, placePick, syncNfl } from '../src/store.js';

test('a tied NFL game returns the stake without awarding a collectible', () => {
  const store = createStore();
  const game = {
    id: 'bdl-refund-test', source: 'balldontlie',
    home: 'Buffalo Bills', away: 'Kansas City Chiefs',
    status: 'scheduled', homeScore: null, awayScore: null,
    kickoff: new Date(Date.now() + 3600000).toISOString(),
  };
  const feed = { configured: true, stale: false, fetchedAt: new Date().toISOString() };
  syncNfl(store, { ...feed, games: [game] });
  const pick = placePick(store, { gameId: game.id, team: game.home, stake: 100 });
  assert.equal(store.account.coins, 900);
  syncNfl(store, { ...feed, games: [{ ...game, status: 'final', homeScore: 21, awayScore: 21 }] });
  assert.equal(pick.status, 'refunded');
  assert.equal(pick.payout, 100);
  assert.equal(store.account.coins, 1000);
  assert.equal(store.collection.length, 0);
});
