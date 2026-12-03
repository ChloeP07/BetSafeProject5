import test from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from '../src/app.js';

async function withServer(run) {
  const server = createApp().listen(0, '127.0.0.1');
  await new Promise((resolve) => server.once('listening', resolve));
  try { await run(`http://127.0.0.1:${server.address().port}`); }
  finally { await new Promise((resolve) => server.close(resolve)); }
}

const call = (base, path, { player, body, method = body ? 'POST' : 'GET' } = {}) => fetch(base + path, {
  method,
  headers: { 'Content-Type': 'application/json', ...(player ? { 'X-Player-Id': player } : {}) },
  body: body ? JSON.stringify(body) : undefined,
});

/** Wins demo-1 for [player] and returns that player's state. */
async function winCard(base, player) {
  await call(base, '/api/picks', { player, body: { gameId: 'demo-1', team: 'Buffalo Bills', stake: 50 } });
  await call(base, '/api/demo/games/demo-1/advance', { player, body: {} });
  return (await call(base, '/api/demo/games/demo-1/advance', { player, body: {} })).json();
}

test('signing in returns that player with their own coins', async () => {
  await withServer(async (base) => {
    const response = await call(base, '/api/players', { body: { name: 'Serene' } });
    assert.equal(response.status, 201);
    const state = await response.json();
    assert.equal(state.playerId, 'serene');
    assert.equal(state.account.name, 'Serene');
    assert.equal(state.account.coins, 1000);
  });
});

test('a bad name is refused with a message', async () => {
  await withServer(async (base) => {
    const response = await call(base, '/api/players', { body: { name: '!' } });
    assert.equal(response.status, 400);
    assert.match((await response.json()).error, /2 to 20/);
  });
});

test('picks made as one player stay with that player', async () => {
  await withServer(async (base) => {
    await call(base, '/api/players', { body: { name: 'Serene' } });
    const serene = await winCard(base, 'serene');
    assert.equal(serene.collection.length, 1);
    const demo = await (await call(base, '/api/state')).json();
    assert.equal(demo.collection.length, 0);
    assert.equal(demo.playerId, 'demo');
  });
});

test('an unknown player is asked to sign in again', async () => {
  await withServer(async (base) => {
    assert.equal((await call(base, '/api/state', { player: 'ghost' })).status, 401);
  });
});

test('two players can trade cards end to end', async () => {
  await withServer(async (base) => {
    await call(base, '/api/players', { body: { name: 'Serene' } });
    await call(base, '/api/players', { body: { name: 'Chloe' } });
    const serene = await winCard(base, 'serene');
    const chloe = await winCard(base, 'chloe');
    const mine = serene.collection[0].id;
    const theirs = chloe.collection[0].id;
    const latest = await (await call(base, '/api/state', { player: 'serene' })).json();
    const chloeAsTrader = latest.traders.find((trader) => trader.id === 'chloe');
    assert.equal(chloeAsTrader.cards[0].id, theirs);

    const offered = await (await call(base, '/api/trades', {
      player: 'serene', body: { toPlayerId: 'chloe', offerCardId: mine, wantCardId: theirs },
    })).json();
    assert.equal(offered.trades[0].direction, 'outgoing');
    assert.equal(offered.trades[0].otherPlayer, 'Chloe');

    const incoming = await (await call(base, '/api/state', { player: 'chloe' })).json();
    assert.equal(incoming.trades[0].direction, 'incoming');
    assert.equal(incoming.trades[0].offerCard.id, mine);

    const accepted = await (await call(base, `/api/trades/${incoming.trades[0].id}/accept`, { player: 'chloe', body: {} })).json();
    assert.deepEqual(accepted.collection.map((card) => card.id), [mine]);
    assert.deepEqual(accepted.trades, []);
    const after = await (await call(base, '/api/state', { player: 'serene' })).json();
    assert.deepEqual(after.collection.map((card) => card.id), [theirs]);
  });
});

test('an unknown trade answer is not found', async () => {
  await withServer(async (base) => {
    for (const answer of ['steal', 'constructor', 'toString']) {
      assert.equal((await call(base, `/api/trades/x/${answer}`, { body: {} })).status, 404);
    }
  });
});
