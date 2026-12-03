import express from 'express';
import { createStore, placePick, advanceDemo, syncNfl, summarizePicks, resetDemo } from './store.js';
import { allViews, playerView, signIn } from './players.js';
import { stateFor } from './state.js';
import { acceptTrade, cancelTrade, declineTrade, offerTrade } from './trades.js';

// The player a request is for, from the X-Player-Id header. No header means
// the shared demo player, so older clients keep working.
const playerOf = (req) => req.get('x-player-id') || undefined;

export function createApp({ store = createStore(), demoEnabled = true, nflFeed = null } = {}) {
  const app = express();
  app.disable('x-powered-by');
  app.use(express.json({ limit: '16kb' }));
  // Reports whether a live feed is plugged in, matching the mode in /api/state.
  app.get('/health', (_req, res) => res.json({
    status: 'ok', service: 'betsafe', mode: store.nfl?.configured ? 'mixed' : 'simulation',
  }));
  async function refreshNfl() {
    if (nflFeed) syncNfl(store, await nflFeed.get(), allViews(store));
  }
  app.get('/api/state', async (req, res) => {
    await refreshNfl();
    res.json(stateFor(store, playerOf(req)));
  });
  app.post('/api/players', (req, res) => {
    const player = signIn(store, req.body?.name);
    res.status(201).json(stateFor(store, player.id));
  });
  app.get('/api/stats', (req, res) => {
    res.json(summarizePicks(playerView(store, playerOf(req))));
  });
  app.post('/api/picks', async (req, res) => {
    // A pick on a real game needs up-to-date data, so the server checks kickoff
    // against the latest schedule.
    if (typeof req.body?.gameId === 'string' && !req.body.gameId.startsWith('demo-')) await refreshNfl();
    placePick(playerView(store, playerOf(req)), req.body);
    res.status(201).json(stateFor(store, playerOf(req)));
  });
  app.post('/api/demo/games/:id/advance', (req, res) => {
    if (!demoEnabled) return res.status(404).json({ error: 'Demo controls are disabled.' });
    advanceDemo(playerView(store, playerOf(req)), req.params.id);
    res.json(stateFor(store, playerOf(req)));
  });
  app.post('/api/demo/reset', (req, res) => {
    if (!demoEnabled) return res.status(404).json({ error: 'Demo controls are disabled.' });
    resetDemo(playerView(store, playerOf(req)));
    res.json(stateFor(store, playerOf(req)));
  });
  app.post('/api/trades', (req, res) => {
    offerTrade(store, playerOf(req), req.body);
    res.status(201).json(stateFor(store, playerOf(req)));
  });
  const answers = { accept: acceptTrade, decline: declineTrade, cancel: cancelTrade };
  app.post('/api/trades/:id/:answer', (req, res) => {
    if (!Object.hasOwn(answers, req.params.answer)) return res.status(404).json({ error: 'Route not found.' });
    const answer = answers[req.params.answer];
    answer(store, playerOf(req), req.params.id);
    res.json(stateFor(store, playerOf(req)));
  });
  app.use((_req, res) => res.status(404).json({ error: 'Route not found.' }));
  app.use((error, _req, res, _next) => {
    const status = error.status ?? 500;
    res.status(status).json({ error: status >= 500 ? 'Server error. Please try again.' : error.message });
  });
  return app;
}
