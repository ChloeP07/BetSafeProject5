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

test('away-team winners receive the correct payout and linked card', () => {
  const { store, game, feed, pick } = setup('Kansas City Chiefs');
  syncNfl(store, { ...feed, games: [{ ...game, status: 'final', homeScore: 10, awayScore: 24 }] });
  assert.equal(pick.status, 'won');
  assert.equal(pick.payout, 200);
  assert.equal(store.account.coins, 1100);
  assert.equal(store.collection.length, 1);
  assert.equal(store.collection[0].team, game.away);
  assert.equal(store.collection[0].pickId, pick.id);
});

test('final games with missing scores remain unsettled', () => {
  const { store, game, feed, pick } = setup();
  for (const scores of [{ homeScore: null, awayScore: 10 }, { homeScore: 20, awayScore: null }]) {
    syncNfl(store, { ...feed, games: [{ ...game, ...scores, status: 'final' }] });
    assert.equal(pick.status, 'pending');
    assert.equal(pick.payout, 0);
    assert.equal(store.account.coins, 900);
    assert.equal(store.collection.length, 0);
  }
});

test('stale final results wait for a fresh feed before settlement', () => {
  const { store, game, feed, pick } = setup();
  const final = { ...game, status: 'final', homeScore: 24, awayScore: 10 };
  syncNfl(store, { ...feed, stale: true, games: [final] });
  assert.equal(pick.status, 'pending');
  assert.equal(store.account.coins, 900);
  assert.equal(store.collection.length, 0);
  syncNfl(store, { ...feed, games: [final] });
  assert.equal(pick.status, 'won');
  assert.equal(store.account.coins, 1100);
  assert.equal(store.collection.length, 1);
});

test('a picked game remains available when the provider window changes', () => {
  const { store, game, feed, pick } = setup();
  const other = { ...game, id: 'bdl-other' };
  syncNfl(store, { ...feed, games: [other] });
  syncNfl(store, { ...feed, games: [] });
  assert.ok(store.games.some(item => item.id === game.id));
  assert.ok(!store.games.some(item => item.id === other.id));
  assert.equal(store.picks[0].id, pick.id);
  assert.equal(pick.status, 'pending');
});

test('real NFL losses award neither coins nor cards', () => {
  const { store, game, feed, pick } = setup();
  syncNfl(store, { ...feed, games: [{ ...game, status: 'final', homeScore: 10, awayScore: 24 }] });
  assert.equal(pick.status, 'lost');
  assert.equal(pick.payout, 0);
  assert.equal(store.account.coins, 900);
  assert.equal(store.collection.length, 0);
});

test('repeated tied results refund only once', () => {
  const { store, game, feed, pick } = setup();
  const result = { ...feed, games: [{ ...game, status: 'final', homeScore: 14, awayScore: 14 }] };
  syncNfl(store, result);
  syncNfl(store, result);
  assert.equal(pick.status, 'refunded');
  assert.equal(store.account.coins, 1000);
  assert.equal(store.collection.length, 0);
});
