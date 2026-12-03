import test from 'node:test';
import assert from 'node:assert/strict';
import { createStore, placePick, advanceDemo, resetDemo } from '../src/store.js';

function winDemo(store, gameId, team, stake = 50) {
  placePick(store, { gameId, team, stake });
  advanceDemo(store, gameId);
  advanceDemo(store, gameId);
}

test('cards are numbered in the order they are earned', () => {
  const store = createStore();
  winDemo(store, 'demo-1', 'Buffalo Bills');
  winDemo(store, 'demo-2', 'Philadelphia Eagles');
  assert.deepEqual(store.collection.map((card) => card.serial), [1, 2]);
});

test('card numbers start over after a demo reset', () => {
  const store = createStore();
  winDemo(store, 'demo-1', 'Buffalo Bills');
  resetDemo(store);
  winDemo(store, 'demo-1', 'Buffalo Bills');
  assert.equal(store.collection[0].serial, 1);
});
