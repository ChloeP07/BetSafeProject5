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
