import { createApp } from './app.js';
import { createNflFeed } from './nfl-feed.js';
import { createScoresFeed } from './scores-feed.js';
const port = Number(process.env.PORT || 3000);
const host = process.env.HOST || '127.0.0.1';
// SCORES_PROVIDER picks where real games come from:
//   espn (default)  NFL, NBA, NHL and MLB from ESPN's public scoreboard, no key
//   balldontlie     NFL only, needs BALLDONTLIE_API_KEY
//   off             demo games only
const provider = process.env.SCORES_PROVIDER ?? 'espn';
const feed = provider === 'off' ? null
  : provider === 'balldontlie' ? createNflFeed({ apiKey: process.env.BALLDONTLIE_API_KEY ?? '' })
  : createScoresFeed();
const app = createApp({ demoEnabled: process.env.DEMO_CONTROLS !== 'false', nflFeed: feed });
app.listen(port, host, () => console.log(`BetSafe server: http://${host}:${port} (live games: ${provider})`));
