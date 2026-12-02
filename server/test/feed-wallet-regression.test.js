import test from 'node:test';
import assert from 'node:assert/strict';
import { createStore, placePick, syncNfl } from '../src/store.js';

function setup(stake = 100) {
  const store = createStore();
  const game = { id: 'bdl-wallet', source: 'balldontlie', home: 'Buffalo Bills', away: 'Kansas City Chiefs', status: 'scheduled', homeScore: null, awayScore: null, kickoff: new Date(Date.now() + 3600000).toISOString() };
  const feed = { configured: true, stale: false, fetchedAt: new Date().toISOString() };
  syncNfl(store, { ...feed, games: [game] });
  const pick = placePick(store, { gameId: game.id, team: game.home, stake });
  return { store, game, feed, pick };
}

test('canceled feed refunds maximum stake', () => {
  const {store,game,feed,pick}=setup(250);
  syncNfl(store,{...feed,games:[{...game,status:'canceled'}]});
  assert.equal(pick.payout,250);
  assert.equal(store.account.coins,1000);
});

test('refund preserves daily stake usage', () => {
  const {store,game,feed}=setup(50);
  syncNfl(store,{...feed,games:[{...game,status:'canceled'}]});
  assert.equal(store.account.dailyStaked,50);
});

test('live lead never credits wallet', () => {
  const {store,game,feed,pick}=setup();
  syncNfl(store,{...feed,games:[{...game,status:'live',homeScore:30,awayScore:0}]});
  assert.equal(pick.status,'pending');
  assert.equal(store.account.coins,900);
});

test('postponed game remains pending', () => {
  const {store,game,feed,pick}=setup();
  syncNfl(store,{...feed,games:[{...game,status:'postponed'}]});
  assert.equal(pick.status,'pending');
  assert.equal(store.collection.length,0);
});

test('zero score final refunds stake', () => {
  const {store,game,feed,pick}=setup();
  syncNfl(store,{...feed,games:[{...game,status:'final',homeScore:0,awayScore:0}]});
  assert.equal(pick.status,'refunded');
  assert.equal(store.account.coins,1000);
});

test('repeated win preserves single reward', () => {
  const {store,game,feed}=setup();
  const result={...feed,games:[{...game,status:'final',homeScore:21,awayScore:0}]};
  syncNfl(store,result);
  syncNfl(store,result);
  assert.equal(store.account.coins,1100);
  assert.equal(store.collection.length,1);
});

test('winning reward preserves starter metadata', () => {
  const {store,game,feed}=setup();
  syncNfl(store,{...feed,games:[{...game,status:'final',homeScore:21,awayScore:0}]});
  assert.equal(store.collection[0].name,'Game Day');
  assert.equal(store.collection[0].rarity,'Starter');
});

test('unpicked final awards no coins', () => {
  const store=createStore();
  syncNfl(store,{configured:true,stale:false,games:[{id:'unpicked',source:'balldontlie',status:'final',homeScore:21,awayScore:0}]});
  assert.equal(store.account.coins,1000);
  assert.equal(store.collection.length,0);
});

test('stale cancellation waits for fresh feed', () => {
  const {store,game,feed,pick}=setup();
  const games=[{...game,status:'canceled'}];
  syncNfl(store,{...feed,stale:true,games});
  assert.equal(pick.status,'pending');
  syncNfl(store,{...feed,games});
  assert.equal(pick.status,'refunded');
});

test('feed settlement leaves demo pick pending', () => {
  const {store,game,feed}=setup();
  const demo=placePick(store,{gameId:'demo-1',team:'Buffalo Bills',stake:50});
  syncNfl(store,{...feed,games:[{...game,status:'final',homeScore:21,awayScore:0}]});
  assert.equal(demo.status,'pending');
  assert.equal(store.account.coins,1050);
});

