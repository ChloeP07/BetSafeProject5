import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createScoresFeed, normalizeEvent } from '../src/scores-feed.js';
import { createStore, placePick, syncNfl, advanceDemo } from '../src/store.js';

// The parts of an ESPN scoreboard event that BetSafe reads.
const event = ({ id = '401', state = 'pre', name = 'STATUS_SCHEDULED', detail = '7:00 PM', homeScore = '0', awayScore = '0',
  date = '2030-12-01T00:00Z' } = {}) => ({
  id, date,
  status: { type: { state, name, shortDetail: detail } },
  competitions: [{
    competitors: [
      { homeAway: 'home', score: homeScore, team: { displayName: 'Cleveland Cavaliers', abbreviation: 'CLE', color: '860038', alternateColor: 'bc945c', logo: 'https://example.com/cle.png' } },
      { homeAway: 'away', score: awayScore, team: { displayName: 'Indiana Pacers', abbreviation: 'IND', color: '0c2340', alternateColor: 'zzz' } },
    ],
    odds: [{ details: 'CLE -7.5' }],
  }],
});

test('normalizes a scheduled game with logos but without scores or odds', () => {
  const game = normalizeEvent('nba', event());
  assert.equal(game.id, 'espn-nba-401');
  assert.equal(game.league, 'nba');
  assert.equal(game.source, 'espn');
  assert.equal(game.status, 'scheduled');
  assert.equal(game.home, 'Cleveland Cavaliers');
  assert.equal(game.awayAbbreviation, 'IND');
  assert.equal(game.homeColor, '#860038');
  assert.equal(game.awayAltColor, null, 'a malformed color is dropped');
  assert.equal(game.homeScore, null);
  assert.equal(game.label, 'NBA · scheduled');
  const text = JSON.stringify(game);
  assert.equal(game.homeLogoUrl, 'https://example.com/cle.png');
  assert.ok(!text.includes('-7.5'));
});

test('a live game keeps its score and clock', () => {
  const game = normalizeEvent('nhl', event({ state: 'in', name: 'STATUS_IN_PROGRESS', detail: '2nd - 10:00', homeScore: '2', awayScore: '1' }));
  assert.equal(game.status, 'live');
  assert.equal(game.clock, '2nd - 10:00');
  assert.deepEqual([game.awayScore, game.homeScore], [1, 2]);
});

test('postponed and finished games map to their own statuses', () => {
  assert.equal(normalizeEvent('mlb', event({ name: 'STATUS_POSTPONED' })).status, 'postponed');
  assert.equal(normalizeEvent('mlb', event({ state: 'post', name: 'STATUS_FINAL', homeScore: '5', awayScore: '3' })).status, 'final');
  assert.throws(() => normalizeEvent('nfl', { id: '1' }));
});

test('asks for each day of the week, then only near days every minute', async () => {
  let clock = Date.parse('2030-12-01T12:00:00Z');
  const urls = [];
  const feed = createScoresFeed({
    leagues: ['nba', 'nhl'],
    now: () => clock,
    fetchImpl: async (url) => {
      urls.push(String(url));
      const day = new URL(url).searchParams.get('dates');
      return Response.json({ events: [event({ id: `${urls.length}`, date: `${day.slice(0, 4)}-${day.slice(4, 6)}-${day.slice(6)}T23:00Z` })] });
    },
  });
  const [first, second] = await Promise.all([feed.get(), feed.get()]);
  assert.equal(first, second, 'simultaneous refreshes share one round');
  assert.equal(urls.length, 18, '9 days for each of 2 leagues');
  assert.ok(urls.some((url) => url.includes('basketball/nba') && url.includes('dates=20301129')));
  assert.ok(urls.some((url) => url.includes('hockey/nhl') && url.includes('dates=20301207')));
  assert.equal(first.games.length, 18);
  assert.equal(first.stale, false);
  assert.equal(first.error, null);
  await feed.get();
  assert.equal(urls.length, 18, 'nothing more within the minute');
  clock += 61_000;
  await feed.get();
  assert.equal(urls.length, 24, 'yesterday, today and tomorrow for each league');
  clock += 15 * 60_000;
  await feed.get();
  assert.equal(urls.length, 42, 'the whole week again after 15 minutes');
});

test('one league failing keeps the others and says which', async () => {
  const feed = createScoresFeed({
    leagues: ['nba', 'mlb'],
    fetchImpl: async (url) => (String(url).includes('mlb') ? new Response('nope', { status: 503 }) : Response.json({ events: [event()] })),
  });
  const result = await feed.get();
  assert.equal(result.games.length, 1);
  assert.match(result.error, /MLB/);
  assert.equal(result.stale, true);
});

test('a malformed event is skipped, not the whole league', async () => {
  const feed = createScoresFeed({ leagues: ['nba'], fetchImpl: async () => Response.json({ events: [event(), { id: 'broken' }] }) });
  assert.equal((await feed.get()).games.length, 1);
});

test('real games from any league cannot be simulated and need fresh data', () => {
  const store = createStore();
  const game = normalizeEvent('nba', event({ date: new Date(Date.now() + 3_600_000).toISOString() }));
  syncNfl(store, { configured: true, fetchedAt: new Date().toISOString(), stale: false, games: [game] });
  placePick(store, { gameId: game.id, team: 'Indiana Pacers', stake: 50 });
  assert.throws(() => advanceDemo(store, game.id), /cannot be simulated/);
  syncNfl(store, { configured: true, fetchedAt: new Date().toISOString(), stale: true, games: [{ ...game, id: 'espn-nba-2' }] });
  assert.throws(() => placePick(store, { gameId: 'espn-nba-2', team: 'Indiana Pacers', stake: 50 }), /Fresh live scores/);
});

test('every sport has a demo game that plays out with its own scores', () => {
  const store = createStore();
  const expected = { nfl: [20, 27], nba: [104, 111], nhl: [2, 3], mlb: [3, 5] };
  for (const [league, [away, home]] of Object.entries(expected)) {
    const game = store.games.find((item) => item.league === league);
    assert.ok(game, `a ${league} demo game`);
    store.account.dailyStaked = 0;
    placePick(store, { gameId: game.id, team: game.home, stake: 50 });
    advanceDemo(store, game.id);
    assert.equal(game.status, 'live');
    assert.ok(game.clock);
    advanceDemo(store, game.id);
    assert.deepEqual([game.awayScore, game.homeScore], [away, home]);
    assert.equal(game.clock, null);
  }
});

test('college leagues request the complete division and preserve team IDs and timing', async () => {
  const urls = [];
  const feed = createScoresFeed({ leagues: ['ncaaf', 'ncaam', 'ncaaw'], fetchImpl: async (url) => {
    urls.push(url);
    const raw = event({ state: 'in' });
    raw.competitions[0].competitors.find(side => side.homeAway === 'home').team.id = '150';
    return Response.json({ events: [raw] });
  } });
  const result = await feed.get();
  assert.equal(result.error, null);
  assert.equal(result.games.length, 3);
  assert.ok(urls.every(url => url.searchParams.get('limit') === '1000'));
  assert.ok(urls.filter(url => url.pathname.includes('college-football')).every(url => url.searchParams.get('groups') === '80'));
  assert.ok(urls.filter(url => url.pathname.includes('basketball')).every(url => url.searchParams.get('groups') === '50'));
  assert.ok(result.games.every(game => game.homeTeamId === '150'));
});
