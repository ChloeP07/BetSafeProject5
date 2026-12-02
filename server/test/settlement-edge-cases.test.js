import test from 'node:test';
import assert from 'node:assert/strict';
import { createStore, placePick, syncNfl } from '../src/store.js';

function setup(team = 'Buffalo Bills') {
  const store = createStore();
  const game = { id: 'bdl-edge', source: 'balldontlie', home: 'Buffalo Bills',
    away: 'Kansas City Chiefs', status: 'scheduled', homeScore: null, awayScore: null,
    kickoff: new Date(Date.now() + 3600000).toISOString() };
  const feed = { configured: true, stale: false, fetchedAt: new Date().toISOString() };
  syncNfl(store, { ...feed, games: [game] });
  const pick = placePick(store, { gameId: game.id, team, stake: 100 });
  return { store, game, feed, pick };
}

test('abandoned games refund the stake without a card', () => {
  const { store, game, feed, pick } = setup();
  syncNfl(store, { ...feed, games: [{ ...game, status: 'abandoned' }] });
  assert.equal(pick.status, 'refunded');
  assert.equal(pick.payout, 100);
  assert.equal(store.account.coins, 1000);
  assert.equal(store.collection.length, 0);
});
