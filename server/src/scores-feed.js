import { LEAGUES, LEAGUE_IDS } from './leagues.js';

// Live schedules and scores for every league, from ESPN's public scoreboard
// (no key needed). It is an unofficial, undocumented source, fine for a class
// prototype; a production app should license a sports data provider.
// Only times, statuses, scores, team names, abbreviations and colors are kept.
// Team logos are passed through for the existing UI; betting odds are ignored.
const BASE = 'https://site.api.espn.com/apis/site/v2/sports';
const MINUTE = 60_000;
const DAY = 86_400_000;

const statusFor = (type = {}) => {
  const named = {
    STATUS_POSTPONED: 'postponed', STATUS_CANCELED: 'canceled', STATUS_DELAYED: 'delayed',
    STATUS_SUSPENDED: 'suspended', STATUS_ABANDONED: 'abandoned', STATUS_RAIN_DELAY: 'delayed',
  }[type.name];
  if (named) return named;
  return { pre: 'scheduled', in: 'live', post: 'final' }[type.state] ?? 'unknown';
};

const hex = (value) => (/^[0-9a-f]{6}$/i.test(value ?? '') ? `#${value.toLowerCase()}` : null);

export function normalizeEvent(league, event) {
  const competition = event?.competitions?.[0];
  const side = (where) => competition?.competitors?.find((item) => item.homeAway === where);
  const home = side('home'), away = side('away');
  const start = Date.parse(event?.date);
  if (!event?.id || !home?.team?.displayName || !away?.team?.displayName || !Number.isFinite(start)) {
    throw new Error('Invalid event record');
  }
  const status = statusFor(event.status?.type);
  const score = (team) => {
    if (status === 'scheduled' || status === 'postponed' || status === 'canceled') return null;
    const value = Number(team.score);
    return Number.isInteger(value) && value >= 0 ? value : null;
  };
  const name = LEAGUES[league].name;
  return {
    id: `espn-${league}-${event.id}`, source: 'espn', league,
    home: home.team.displayName, away: away.team.displayName,
    homeAbbreviation: home.team.abbreviation ?? '', awayAbbreviation: away.team.abbreviation ?? '',
    homeTeamId: String(home.team.id ?? home.team.abbreviation ?? ''),
    awayTeamId: String(away.team.id ?? away.team.abbreviation ?? ''),
    homeLogoUrl: home.team.logo ?? null, awayLogoUrl: away.team.logo ?? null,
    homeColor: hex(home.team.color), homeAltColor: hex(home.team.alternateColor),
    awayColor: hex(away.team.color), awayAltColor: hex(away.team.alternateColor),
    status, kickoff: new Date(start).toISOString(),
    // The live clock, such as "Q3 5:12", "2nd - 10:00" or "Top 5th".
    clock: status === 'live' ? String(event.status?.type?.shortDetail ?? '') : null,
    label: status === 'scheduled' ? `${name} · scheduled` : `${name} · ${status}`,
    homeScore: score(home), awayScore: score(away),
  };
}

// The scoreboard takes one day per request. Days near today, and any day with
// a game in progress, refresh every minute; the rest of the week every 15
// minutes. Several phones refreshing at once share one round of requests.
const NEAR_TTL = MINUTE, FAR_TTL = 15 * MINUTE;
const WINDOW = [-2, 6];

export function createScoresFeed({ leagues = LEAGUE_IDS, fetchImpl = fetch, now = Date.now } = {}) {
  // `${league}:${YYYYMMDD}` -> { games, at, near }
  const days = new Map();
  let fetchedAt = null, retryAt = 0, inflight = null, error = null;
  const dayKey = (offset) => new Date(now() + offset * DAY).toISOString().slice(0, 10).replaceAll('-', '');
  const wanted = () => leagues.flatMap((league) => {
    const list = [];
    for (let offset = WINDOW[0]; offset <= WINDOW[1]; offset++) list.push({ league, day: dayKey(offset), near: Math.abs(offset) <= 1 });
    return list;
  });
  const result = () => {
    const keys = new Set(wanted().map(({ league, day }) => `${league}:${day}`));
    // A game listed under two days, such as one running past midnight UTC,
    // appears once.
    const games = [...new Map([...days].filter(([key]) => keys.has(key))
      .flatMap(([, entry]) => entry.games).map((game) => [game.id, game])).values()];
    return {
      configured: true, source: 'ESPN', leagues,
      games: games.sort((a, b) => a.kickoff.localeCompare(b.kickoff)),
      fetchedAt, stale: !fetchedAt || now() - Date.parse(fetchedAt) > 2 * MINUTE || error !== null,
      error, refreshSeconds: 60,
    };
  };
  async function requestDay({ league, day }) {
    const url = new URL(`${BASE}/${LEAGUES[league].espnPath}/scoreboard`);
    url.searchParams.set('dates', day);
    // College defaults can show only ranked teams; include the full division.
    if (LEAGUES[league].group) url.searchParams.set('groups', LEAGUES[league].group);
    url.searchParams.set('limit', '1000');
    const response = await fetchImpl(url, { signal: AbortSignal.timeout(7000) });
    if (!response.ok) throw new Error(`HTTP ${response.status}`);
    const body = await response.json();
    if (!Array.isArray(body.events)) throw new Error('Incomplete response');
    // A single malformed event is skipped rather than losing the day.
    const games = body.events.flatMap((event) => {
      try { return [normalizeEvent(league, event)]; } catch { return []; }
    });
    days.set(`${league}:${day}`, { games, at: now() });
  }
  async function request() {
    retryAt = now() + MINUTE;
    const due = wanted().filter(({ league, day, near }) => {
      const entry = days.get(`${league}:${day}`);
      const live = entry?.games.some((game) => game.status === 'live');
      return !entry || now() - entry.at >= (near || live ? NEAR_TTL : FAR_TTL);
    });
    const outcomes = await Promise.allSettled(due.map(requestDay));
    const failed = [...new Set(due.filter((_, index) => outcomes[index].status === 'rejected').map(({ league }) => league))];
    // Never expose upstream response bodies or headers.
    error = failed.length === 0 ? null
      : `Could not refresh ${failed.map((league) => LEAGUES[league].name).join(', ')} scores. Showing the last available schedule, if any.`;
    if (failed.length < leagues.length) fetchedAt = new Date(now()).toISOString();
    return result();
  }
  return {
    async get() {
      if (inflight) return inflight;
      if (now() < retryAt) return result();
      inflight = request();
      try { return await inflight; } finally { inflight = null; }
    },
  };
}
