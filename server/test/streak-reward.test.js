import test from 'node:test';
import assert from 'node:assert/strict';
import { createStore, placePick, advanceDemo, syncNfl, STREAK_REWARD_EVERY } from '../src/store.js';

// Demo home teams always win, so picking the home team is a guaranteed win.
const HOME = { 'demo-1': 'Buffalo Bills', 'demo-2': 'Philadelphia Eagles', 'demo-3': 'Chicago Bears' };
const AWAY = { 'demo-1': 'Kansas City Chiefs', 'demo-2': 'Dallas Cowboys', 'demo-3': 'Green Bay Packers' };

function play(store, gameId, team) {
  placePick(store, { gameId, team, stake: 50 });
  advanceDemo(store, gameId);
  advanceDemo(store, gameId);
}

const streakCards = (store) => store.collection.filter((card) => card.name === 'Hot Streak');

test('a streak card needs three wins in a row', () => {
  assert.equal(STREAK_REWARD_EVERY, 3);
});

test('two wins earn Game Day cards but no streak card', () => {
  const store = createStore();
  play(store, 'demo-1', HOME['demo-1']);
  play(store, 'demo-2', HOME['demo-2']);
  assert.equal(store.collection.length, 2);
  assert.equal(streakCards(store).length, 0);
});

test('three wins in a row add one Rare Hot Streak card', () => {
  const store = createStore();
  for (const id of ['demo-1', 'demo-2', 'demo-3']) play(store, id, HOME[id]);
  const [card] = streakCards(store);
  assert.equal(streakCards(store).length, 1);
  assert.equal(card.rarity, 'Rare');
  assert.equal(card.team, 'Chicago Bears');
  assert.equal(card.position, '3 wins in a row');
  assert.equal(card.pickId, store.picks.at(-1).id);
});

test('a loss in the middle means no streak card', () => {
  const store = createStore();
  play(store, 'demo-1', HOME['demo-1']);
  play(store, 'demo-2', AWAY['demo-2']);
  play(store, 'demo-3', HOME['demo-3']);
  assert.equal(streakCards(store).length, 0);
});
