import test from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from '../src/app.js';
import { createStore } from '../src/store.js';

async function health(store) {
  const server = createApp({ store }).listen(0, '127.0.0.1');
  await new Promise((resolve) => server.once('listening', resolve));
  try { return await (await fetch(`http://127.0.0.1:${server.address().port}/health`)).json(); }
  finally { await new Promise((resolve) => server.close(resolve)); }
}

test('health reports simulation mode without a live feed', async () => {
  assert.equal((await health(createStore())).mode, 'simulation');
});

test('health reports mixed mode once a live feed is configured', async () => {
  const store = createStore();
  store.nfl = { configured: true };
  assert.equal((await health(store)).mode, 'mixed');
});
