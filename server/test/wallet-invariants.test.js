import test from 'node:test';
import assert from 'node:assert/strict';
import { createStore, placePick, advanceDemo, snapshot } from '../src/store.js';

function finish(team, stake) {
  const store = createStore();
  const pick = placePick(store, { gameId: 'demo-1', team, stake });
  advanceDemo(store, 'demo-1');
  advanceDemo(store, 'demo-1');
  return { store, pick };
}

test('winning settlement preserves daily usage', () => {
  const { store, pick } = finish('Buffalo Bills', 250);
  assert.equal(pick.payout, 500);
  assert.equal(store.account.dailyStaked, 250);
});

test('losing settlement preserves daily usage', () => {
  const { store, pick } = finish('Kansas City Chiefs', 50);
  assert.equal(pick.status, 'lost');
  assert.equal(store.account.dailyStaked, 50);
});

test('minimum stake win returns twice stake', () => {
  const { store, pick } = finish('Buffalo Bills', 50);
  assert.equal(pick.payout, 100);
  assert.equal(store.account.coins, 1050);
});

test('maximum stake loss deducts only stake', () => {
  const { store, pick } = finish('Kansas City Chiefs', 250);
  assert.equal(pick.payout, 0);
  assert.equal(store.account.coins, 750);
});

test('finished demo cannot pay twice', () => {
  const { store } = finish('Buffalo Bills', 100);
  assert.throws(() => advanceDemo(store, 'demo-1'), { status: 409 });
  assert.equal(store.account.coins, 1100);
  assert.equal(store.collection.length, 1);
});

test('duplicate pick does not debit wallet', () => {
  const store = createStore();
  placePick(store, { gameId: 'demo-1', team: 'Buffalo Bills', stake: 100 });
  assert.throws(() => placePick(store, { gameId: 'demo-1', team: 'Buffalo Bills', stake: 100 }), { status: 409 });
  assert.equal(store.account.coins, 900);
  assert.equal(store.account.dailyStaked, 100);
});

test('invalid team leaves wallet unchanged', () => {
  const store = createStore();
  assert.throws(() => placePick(store, { gameId: 'demo-1', team: 'Other', stake: 100 }), { status: 400 });
  assert.equal(store.account.coins, 1000);
  assert.equal(store.picks.length, 0);
});

test('invalid stake leaves daily usage unchanged', () => {
  const store = createStore();
  assert.throws(() => placePick(store, { gameId: 'demo-1', team: 'Buffalo Bills', stake: 75 }), { status: 400 });
  assert.equal(store.account.dailyStaked, 0);
  assert.equal(store.account.coins, 1000);
});

test('daily limit rejection preserves wallet', () => {
  const store = createStore();
  placePick(store, { gameId: 'demo-1', team: 'Buffalo Bills', stake: 250 });
  placePick(store, { gameId: 'demo-2', team: 'Philadelphia Eagles', stake: 250 });
  assert.throws(() => placePick(store, { gameId: 'demo-3', team: 'Chicago Bears', stake: 50 }), { status: 400 });
  assert.equal(store.account.coins, 500);
  assert.equal(store.picks.length, 2);
});

test('daily reset preserves balance and rewards', () => {
  const { store } = finish('Buffalo Bills', 100);
  store.day = '2000-01-01';
  snapshot(store);
  assert.equal(store.account.dailyStaked, 0);
  assert.equal(store.account.coins, 1100);
  assert.equal(store.collection.length, 1);
});

