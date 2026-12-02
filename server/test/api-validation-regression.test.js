import test from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from '../src/app.js';

async function withServer(options, run) {
  const server = createApp(options).listen(0, '127.0.0.1');
  await new Promise(resolve => server.once('listening', resolve));
  try { await run(`http://127.0.0.1:${server.address().port}`); }
  finally { await new Promise(resolve => server.close(resolve)); }
}
const post = (base, body) => fetch(base + '/api/picks', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
const state = async base => (await fetch(base + '/api/state')).json();

test('unknown route returns JSON error', async () => {
  await withServer({}, async base => {
    const response = await fetch(base + '/missing');
    assert.equal(response.status, 404);
    assert.equal((await response.json()).error, 'Route not found.');
  });
});

test('malformed JSON returns client error', async () => {
  await withServer({}, async base => {
    const response = await fetch(base + '/api/picks', {method:'POST',headers:{'Content-Type':'application/json'},body:'{'});
    assert.equal(response.status, 400);
    assert.equal(typeof (await response.json()).error, 'string');
  });
});

test('unknown game returns not found', async () => {
  await withServer({}, async base => {
    const response = await post(base,{gameId:'missing',team:'Buffalo Bills',stake:100});
    assert.equal(response.status,404);
    assert.equal((await response.json()).error,'Game not found.');
  });
});

test('invalid team returns validation message', async () => {
  await withServer({}, async base => {
    const response = await post(base,{gameId:'demo-1',team:'Other',stake:100});
    assert.equal(response.status,400);
    assert.equal((await response.json()).error,'Choose a team in this game.');
  });
});

test('string stake is rejected', async () => {
  await withServer({}, async base => {
    const response = await post(base,{gameId:'demo-1',team:'Buffalo Bills',stake:'100'});
    assert.equal(response.status,400);
    assert.equal((await state(base)).account.coins,1000);
  });
});

test('client supplied status cannot settle pick', async () => {
  await withServer({}, async base => {
    const response = await post(base,{gameId:'demo-1',team:'Buffalo Bills',stake:100,status:'won',payout:5000});
    assert.equal(response.status,201);
    const data=await response.json();
    assert.equal(data.picks[0].status,'pending');
    assert.equal(data.picks[0].payout,0);
  });
});

test('advance without pick preserves game', async () => {
  await withServer({}, async base => {
    const response=await fetch(base+'/api/demo/games/demo-1/advance',{method:'POST'});
    assert.equal(response.status,409);
    assert.equal((await state(base)).games[0].status,'scheduled');
  });
});

test('unknown demo advance returns not found', async () => {
  await withServer({}, async base => {
    const response=await fetch(base+'/api/demo/games/missing/advance',{method:'POST'});
    assert.equal(response.status,404);
    assert.equal((await response.json()).error,'Game not found.');
  });
});

test('failed feed refresh hides internal error', async () => {
  await withServer({nflFeed:{get:async()=>{throw new Error('private detail');}}}, async base => {
    const response=await fetch(base+'/api/state');
    assert.equal(response.status,500);
    assert.equal((await response.json()).error,'Server error. Please try again.');
  });
});

test('settled snapshot matches subsequent refresh', async () => {
  await withServer({}, async base => {
    await post(base,{gameId:'demo-1',team:'Buffalo Bills',stake:100});
    await fetch(base+'/api/demo/games/demo-1/advance',{method:'POST'});
    const response=await fetch(base+'/api/demo/games/demo-1/advance',{method:'POST'});
    assert.equal(response.status,200);
    const settled=await response.json();
    const refreshed=await state(base);
    assert.deepEqual(refreshed.account,settled.account);
    assert.deepEqual(refreshed.picks,settled.picks);
    assert.deepEqual(refreshed.collection,settled.collection);
  });
});

