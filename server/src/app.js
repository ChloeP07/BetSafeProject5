import express from 'express';
import { createStore, snapshot, placePick, advanceDemo, syncNfl, summarizePicks, resetDemo } from './store.js';

export function createApp({ store = createStore(), demoEnabled = true, nflFeed = null } = {}) {
  const app = express();
  app.disable('x-powered-by');
  app.use(express.json({ limit: '16kb' }));
  // Reports whether a live feed is plugged in, matching the mode in /api/state.
  app.get('/health', (_req, res) => res.json({
    status: 'ok', service: 'betsafe', mode: store.nfl?.configured ? 'mixed' : 'simulation',
  }));
  async function refreshNfl() {
    if (nflFeed) syncNfl(store, await nflFeed.get());
  }
  app.get('/api/state', async (_req, res) => {
    await refreshNfl();
    res.json(snapshot(store));
  });
  app.get('/api/stats', (_req, res) => {
    res.json(summarizePicks(store));
  });
  app.post('/api/picks', async (req, res) => {
    // A pick on a real game needs up-to-date data, so the server checks kickoff
    // against the latest schedule.
    if (typeof req.body?.gameId === 'string' && !req.body.gameId.startsWith('demo-')) await refreshNfl();
    placePick(store, req.body);
    res.status(201).json(snapshot(store));
  });
  app.post('/api/demo/games/:id/advance', (req, res) => {
    if (!demoEnabled) return res.status(404).json({ error: 'Demo controls are disabled.' });
    advanceDemo(store, req.params.id);
    res.json(snapshot(store));
  });
  app.post('/api/demo/reset', (_req, res) => {
    if (!demoEnabled) return res.status(404).json({ error: 'Demo controls are disabled.' });
    resetDemo(store);
    res.json(snapshot(store));
  });
  app.use((_req, res) => res.status(404).json({ error: 'Route not found.' }));
  app.use((error, _req, res, _next) => {
    const status = error.status ?? 500;
    res.status(status).json({ error: status >= 500 ? 'Server error. Please try again.' : error.message });
  });
  return app;
}
