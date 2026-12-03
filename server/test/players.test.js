import test from 'node:test';
import assert from 'node:assert/strict';
import { createStore, placePick, advanceDemo, resetDemo, snapshot } from '../src/store.js';
import { signIn, playerView, allViews, playerIdFor } from '../src/players.js';

test('signing in creates a player with their own coins', () => {
  const store = createStore();
  const player = signIn(store, '  Serene  Davis ');
  assert.deepEqual(player, { id: 'serene-davis', name: 'Serene Davis' });
  const view = playerView(store, player.id);
  assert.equal(view.account.name, 'Serene Davis');
  assert.equal(view.account.coins, 1000);
});

test('signing in again returns the same player', () => {
  const store = createStore();
  signIn(store, 'Chloe');
  placePick(playerView(store, 'chloe'), { gameId: 'demo-1', team: 'Buffalo Bills', stake: 100 });
  signIn(store, 'chloe');
  assert.equal(playerView(store, 'chloe').account.coins, 900);
});

test('names must be 2 to 20 letters, numbers or spaces', () => {
  const store = createStore();
  for (const bad of ['', 'a', 'x'.repeat(21), 'semi;colon', null, 42]) {
    assert.throws(() => signIn(store, bad), (error) => error.status === 400);
  }
});

test('the demo name is reserved', () => {
  assert.throws(() => signIn(createStore(), 'Demo'), (error) => error.status === 409);
});

test('an unknown player id asks to sign in again', () => {
  assert.throws(() => playerView(createStore(), 'nobody'), (error) => error.status === 401);
});

test('no player id means the shared demo player', () => {
  const store = createStore();
  assert.equal(playerView(store, undefined), store);
  assert.equal(playerView(store, 'demo'), store);
});

test('players have separate picks, coins and demo games', () => {
  const store = createStore();
  signIn(store, 'Serene');
  signIn(store, 'Chloe');
  const serene = playerView(store, 'serene');
  placePick(serene, { gameId: 'demo-1', team: 'Buffalo Bills', stake: 100 });
  advanceDemo(serene, 'demo-1');
  advanceDemo(serene, 'demo-1');
  const chloe = playerView(store, 'chloe');
  assert.equal(chloe.account.coins, 1000);
  assert.equal(chloe.collection.length, 0);
  assert.equal(chloe.games.find((game) => game.id === 'demo-1').status, 'scheduled');
  placePick(chloe, { gameId: 'demo-1', team: 'Buffalo Bills', stake: 50 });
  assert.equal(serene.collection.length, 1);
  assert.equal(store.picks.length, 0);
});

test('live games are shared by every player', () => {
  const store = createStore();
  signIn(store, 'Serene');
  store.games.push({ id: 'feed-1', source: 'espn', status: 'scheduled' });
  assert.ok(playerView(store, 'serene').games.some((game) => game.id === 'feed-1'));
});

test('a reset starts a player over but keeps their name', () => {
  const store = createStore();
  signIn(store, 'Serene');
  const view = playerView(store, 'serene');
  placePick(view, { gameId: 'demo-1', team: 'Buffalo Bills', stake: 100 });
  resetDemo(view);
  assert.equal(view.account.coins, 1000);
  assert.equal(view.account.name, 'Serene');
  assert.deepEqual(view.picks, []);
});

test("a player's state leaves out everyone else", () => {
  const store = createStore();
  signIn(store, 'Serene');
  const state = snapshot(playerView(store, 'serene'));
  assert.equal(state.players, undefined);
  assert.equal(state.account.name, 'Serene');
  assert.equal(snapshot(store).players, undefined);
});

test('every view lists the demo player first', () => {
  const store = createStore();
  signIn(store, 'Serene');
  const views = allViews(store);
  assert.equal(views.length, 2);
  assert.equal(views[0], store);
  assert.equal(playerIdFor('Big Ben'), 'big-ben');
});
