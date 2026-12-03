import test from 'node:test';
import assert from 'node:assert/strict';
import { createStore, placePick, advanceDemo, summarizePicks } from '../src/store.js';

const finish = (store, gameId) => { advanceDemo(store, gameId); advanceDemo(store, gameId); };

test('summary is empty before any picks', () => {
  assert.deepEqual(summarizePicks(createStore()), {
    total: 0, pending: 0, won: 0, lost: 0, refunded: 0, winRate: null, net: 0,
    currentStreak: 0, bestStreak: 0, winsToNextStreakCard: 3,
  });
});

test('summary counts pending picks without changing the net', () => {
  const store = createStore();
  placePick(store, { gameId: 'demo-1', team: 'Buffalo Bills', stake: 100 });
  const summary = summarizePicks(store);
  assert.equal(summary.pending, 1);
  assert.equal(summary.net, 0);
  assert.equal(summary.winRate, null);
});

test('summary reports wins, losses, win rate and net coins', () => {
  const store = createStore();
  placePick(store, { gameId: 'demo-1', team: 'Buffalo Bills', stake: 100 });
  placePick(store, { gameId: 'demo-2', team: 'Dallas Cowboys', stake: 50 });
  finish(store, 'demo-1');
  finish(store, 'demo-2');
  const summary = summarizePicks(store);
  assert.equal(summary.won, 1);
  assert.equal(summary.lost, 1);
  assert.equal(summary.winRate, 50);
  assert.equal(summary.net, 100 - 50);
});

test('refunded picks count separately and do not change the net', () => {
  const store = createStore();
  store.picks.push({ id: 'r1', gameId: 'x', team: 'A', stake: 100, status: 'refunded', payout: 100 });
  const summary = summarizePicks(store);
  assert.equal(summary.refunded, 1);
  assert.equal(summary.net, 0);
  assert.equal(summary.winRate, null);
});

const settled = (status) => ({ id: status + Math.random(), gameId: 'x', team: 'A', stake: 50, status,
  payout: status === 'won' ? 100 : status === 'refunded' ? 50 : 0 });

test('a loss resets the current streak but keeps the best one', () => {
  const store = createStore();
  store.picks.push(settled('won'), settled('won'), settled('lost'), settled('won'));
  const { currentStreak, bestStreak } = summarizePicks(store);
  assert.equal(currentStreak, 1);
  assert.equal(bestStreak, 2);
});

test('refunds and pending picks do not break a streak', () => {
  const store = createStore();
  store.picks.push(settled('won'), settled('refunded'), settled('pending'), settled('won'));
  const { currentStreak, bestStreak } = summarizePicks(store);
  assert.equal(currentStreak, 2);
  assert.equal(bestStreak, 2);
});

test('summary counts down the wins needed for the next streak card', () => {
  const store = createStore();
  store.picks.push(settled('won'), settled('won'));
  assert.equal(summarizePicks(store).winsToNextStreakCard, 1);
  store.picks.push(settled('won'));
  assert.equal(summarizePicks(store).winsToNextStreakCard, 3);
});
