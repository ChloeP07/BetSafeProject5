import test from 'node:test';
import assert from 'node:assert/strict';
import { createStore } from '../src/store.js';
import { signIn, playerView } from '../src/players.js';
import { offerTrade, acceptTrade, declineTrade, cancelTrade } from '../src/trades.js';

/** Two signed-in players, each holding one card. */
function twoPlayers() {
  const store = createStore();
  signIn(store, 'Serene');
  signIn(store, 'Chloe');
  playerView(store, 'serene').collection.push({ id: 'bills', team: 'Buffalo Bills', name: 'Game Day', rarity: 'Starter' });
  playerView(store, 'chloe').collection.push({ id: 'bears', team: 'Chicago Bears', name: 'Hot Streak', rarity: 'Rare' });
  return store;
}
const offer = (store) => offerTrade(store, 'serene', { toPlayerId: 'chloe', offerCardId: 'bills', wantCardId: 'bears' });
const cards = (store, id) => playerView(store, id).collection.map((card) => card.id);
const fails = (status) => (error) => error.status === status;

test('an offer moves nothing until it is accepted', () => {
  const store = twoPlayers();
  const trade = offer(store);
  assert.equal(trade.status, 'pending');
  assert.deepEqual(cards(store, 'serene'), ['bills']);
  assert.deepEqual(cards(store, 'chloe'), ['bears']);
});

test('accepting swaps the two cards', () => {
  const store = twoPlayers();
  const trade = offer(store);
  acceptTrade(store, 'chloe', trade.id);
  assert.equal(trade.status, 'accepted');
  assert.deepEqual(cards(store, 'serene'), ['bears']);
  assert.deepEqual(cards(store, 'chloe'), ['bills']);
});

test('only the player offered the trade can accept or decline it', () => {
  const store = twoPlayers();
  const trade = offer(store);
  assert.throws(() => acceptTrade(store, 'serene', trade.id), fails(403));
  assert.throws(() => declineTrade(store, 'serene', trade.id), fails(403));
});

test('declining leaves both cards where they were', () => {
  const store = twoPlayers();
  const trade = offer(store);
  declineTrade(store, 'chloe', trade.id);
  assert.equal(trade.status, 'declined');
  assert.deepEqual(cards(store, 'serene'), ['bills']);
});

test('only the player who offered can cancel', () => {
  const store = twoPlayers();
  const trade = offer(store);
  assert.throws(() => cancelTrade(store, 'chloe', trade.id), fails(403));
  cancelTrade(store, 'serene', trade.id);
  assert.equal(trade.status, 'canceled');
});

test('a finished trade cannot be answered again', () => {
  const store = twoPlayers();
  const trade = offer(store);
  acceptTrade(store, 'chloe', trade.id);
  assert.throws(() => acceptTrade(store, 'chloe', trade.id), fails(409));
  assert.throws(() => acceptTrade(store, 'chloe', 'missing'), fails(404));
});

test('you can only offer your own card for one they have', () => {
  const store = twoPlayers();
  assert.throws(() => offerTrade(store, 'serene', { toPlayerId: 'chloe', offerCardId: 'bears', wantCardId: 'bears' }), fails(400));
  assert.throws(() => offerTrade(store, 'serene', { toPlayerId: 'chloe', offerCardId: 'bills', wantCardId: 'bills' }), fails(400));
  assert.throws(() => offerTrade(store, 'serene', { toPlayerId: 'serene', offerCardId: 'bills', wantCardId: 'bills' }), fails(400));
  assert.throws(() => offerTrade(store, 'serene', { toPlayerId: 'nobody', offerCardId: 'bills', wantCardId: 'bears' }), fails(401));
});

test('a card can be in only one open offer at a time', () => {
  const store = twoPlayers();
  offer(store);
  assert.throws(() => offer(store), fails(409));
});

test('a card that left in the meantime cancels the trade', () => {
  const store = twoPlayers();
  const trade = offer(store);
  playerView(store, 'serene').collection = [];
  assert.throws(() => acceptTrade(store, 'chloe', trade.id), fails(409));
  assert.equal(trade.status, 'canceled');
  assert.deepEqual(cards(store, 'chloe'), ['bears']);
});

test('the demo player can trade too', () => {
  const store = twoPlayers();
  store.collection.push({ id: 'demo-card', team: 'Boston Bruins', name: 'Game Day', rarity: 'Starter' });
  const trade = offerTrade(store, undefined, { toPlayerId: 'chloe', offerCardId: 'demo-card', wantCardId: 'bears' });
  acceptTrade(store, 'chloe', trade.id);
  assert.deepEqual(store.collection.map((card) => card.id), ['bears']);
});
