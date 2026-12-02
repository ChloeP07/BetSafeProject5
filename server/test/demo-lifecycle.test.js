import test from 'node:test';
import assert from 'node:assert/strict';
import { createStore, placePick, advanceDemo } from '../src/store.js';

test('finishing one demo does not settle another pending pick', () => {
 const store = createStore();
 const first = placePick(store, {gameId:'demo-1',team:'Buffalo Bills',stake:100});
 const second = placePick(store, {gameId:'demo-2',team:'Philadelphia Eagles',stake:50});
 advanceDemo(store,'demo-1'); advanceDemo(store,'demo-1');
 assert.equal(first.status,'won');
 assert.equal(second.status,'pending');
 assert.equal(store.account.coins,1050);
 assert.equal(store.collection.length,1);
});

test('starting a simulation does not settle its pick', () => {
 const store = createStore();
 const pick = placePick(store,{gameId:'demo-1',team:'Buffalo Bills',stake:100});
 advanceDemo(store,'demo-1');
 assert.equal(pick.status,'pending');
 assert.equal(pick.payout,0);
 assert.equal(store.account.coins,900);
 assert.equal(store.collection.length,0);
});

test('simulation cannot start without a pick', () => {
 const store = createStore();
 assert.throws(()=>advanceDemo(store,'demo-1'),{status:409});
 assert.equal(store.games[0].status,'scheduled');
 assert.equal(store.account.coins,1000);
});
