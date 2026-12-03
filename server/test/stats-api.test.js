import test from 'node:test';
import assert from 'node:assert/strict';
import { withServer } from '../testing/server.js';


const post = (url, body) => fetch(url, {
  method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body ?? {}),
});

test('stats endpoint starts empty', async () => {
  await withServer({}, async (base) => {
    const response = await fetch(`${base}/api/stats`);
    assert.equal(response.status, 200);
    const stats = await response.json();
    assert.equal(stats.total, 0);
    assert.equal(stats.winRate, null);
  });
});

test('stats endpoint reflects a settled demo win', async () => {
  await withServer({}, async (base) => {
    await post(`${base}/api/picks`, { gameId: 'demo-1', team: 'Buffalo Bills', stake: 100 });
    await post(`${base}/api/demo/games/demo-1/advance`);
    await post(`${base}/api/demo/games/demo-1/advance`);
    const stats = await (await fetch(`${base}/api/stats`)).json();
    assert.equal(stats.won, 1);
    assert.equal(stats.winRate, 100);
    assert.equal(stats.net, 100);
    assert.equal(stats.currentStreak, 1);
  });
});

test('demo reset route clears picks and restores coins', async () => {
  await withServer({}, async (base) => {
    await post(`${base}/api/picks`, { gameId: 'demo-1', team: 'Buffalo Bills', stake: 100 });
    const response = await post(`${base}/api/demo/reset`);
    assert.equal(response.status, 200);
    const state = await response.json();
    assert.equal(state.account.coins, 1000);
    assert.deepEqual(state.picks, []);
    assert.equal((await (await fetch(`${base}/api/stats`)).json()).total, 0);
  });
});

test('demo reset route is hidden when demo controls are off', async () => {
  await withServer({ demoEnabled: false }, async (base) => {
    assert.equal((await post(`${base}/api/demo/reset`)).status, 404);
  });
});
