import test from 'node:test';
import assert from 'node:assert/strict';
import { createStore, placePick, advanceDemo, resetDemo } from '../src/store.js';

test('reset restores coins, picks, collection and demo games', () => {
  const store = createStore();
  placePick(store, { gameId: 'demo-1', team: 'Buffalo Bills', stake: 100 });
  advanceDemo(store, 'demo-1');
  advanceDemo(store, 'demo-1');
  resetDemo(store);
  assert.equal(store.account.coins, 1000);
  assert.equal(store.account.dailyStaked, 0);
  assert.deepEqual(store.picks, []);
  assert.deepEqual(store.collection, []);
  assert.equal(store.games.find((game) => game.id === 'demo-1').status, 'scheduled');
});

test('reset keeps live feed games', () => {
  const store = createStore();
  store.games.push({ id: 'feed-1', source: 'espn', status: 'scheduled' });
  resetDemo(store);
  assert.ok(store.games.some((game) => game.id === 'feed-1'));
  assert.equal(store.games.filter((game) => game.id.startsWith('demo-')).length, 6);
});
