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

const named = (store, name) => store.collection.filter((card) => card.name === name);

test('winning a 250-coin pick adds an Epic Big Call card', () => {
  const store = createStore();
  winDemo(store, 'demo-1', 'Buffalo Bills', 250);
  const [card] = named(store, 'Big Call');
  assert.equal(card.rarity, 'Epic');
  assert.equal(card.team, 'Buffalo Bills');
  assert.equal(card.position, 'Won a 250-coin pick');
  assert.equal(named(store, 'Game Day').length, 1);
});

test('smaller winning picks do not earn a Big Call card', () => {
  const store = createStore();
  winDemo(store, 'demo-1', 'Buffalo Bills', 100);
  assert.equal(named(store, 'Big Call').length, 0);
});

test('losing a 250-coin pick earns nothing', () => {
  const store = createStore();
  winDemo(store, 'demo-1', 'Kansas City Chiefs', 250);
  assert.equal(store.collection.length, 0);
});
