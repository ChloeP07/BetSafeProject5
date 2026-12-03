import { randomUUID } from 'node:crypto';
import { fail } from './errors.js';

// A demo game, one per sport, so the full pick flow can be tried at any time.
// Team colors are plain facts used for the app's own badges.
const demo = (id, league, [away, awayAbbreviation, awayColor, awayAltColor], [home, homeAbbreviation, homeColor, homeAltColor]) => ({
  id, league, away, home, awayAbbreviation, homeAbbreviation, awayColor, awayAltColor, homeColor, homeAltColor,
  label: 'Demo matchup', status: 'scheduled', awayScore: 0, homeScore: 0,
});

// How each sport's simulation plays out: a live score with its clock, then the
// final. The home team always wins, so a video or a test can be repeated.
const SIMULATION = {
  nfl: { live: [20, 24, 'Q4 2:31', 'fourth quarter'], final: [20, 27] },
  nba: { live: [96, 101, 'Q4 3:12', 'fourth quarter'], final: [104, 111] },
  nhl: { live: [1, 2, '3rd 6:40', 'third period'], final: [2, 3] },
  mlb: { live: [3, 4, 'Bot 8th', 'eighth inning'], final: [3, 5] },
};

/** Games from a live feed, as opposed to the app's own demo games. */
export const isFeedGame = (game) => Boolean(game.source);

// Deliberately fictional fixtures: no real schedule, odds, or results are claimed.
export function createStore() {
  return {
    day: new Date().toISOString().slice(0, 10),
    account: { id: 'demo', name: 'Demo player', coins: 1000, dailyLimit: 500, dailyStaked: 0 },
    games: [
      demo('demo-1', 'nfl', ['Kansas City Chiefs', 'KC', '#e31837', '#ffb612'], ['Buffalo Bills', 'BUF', '#00338d', '#d50a0a']),
      demo('demo-2', 'nfl', ['Dallas Cowboys', 'DAL', '#002a5c', '#b0b7bc'], ['Philadelphia Eagles', 'PHI', '#06424d', '#a5acaf']),
      demo('demo-3', 'nfl', ['Green Bay Packers', 'GB', '#204e32', '#ffb612'], ['Chicago Bears', 'CHI', '#0b1c3a', '#e64100']),
      demo('demo-4', 'nba', ['Boston Celtics', 'BOS', '#008348', '#ffffff'], ['Los Angeles Lakers', 'LAL', '#552583', '#fdb927']),
      demo('demo-5', 'nhl', ['New York Rangers', 'NYR', '#0038a8', '#ce1126'], ['Boston Bruins', 'BOS', '#231f20', '#fcb514']),
      demo('demo-6', 'mlb', ['New York Yankees', 'NYY', '#132448', '#c4ced4'], ['Los Angeles Dodgers', 'LAD', '#005a9c', '#ef3e42']),
    ],
    picks: [],
    collection: [],
  };
}

function requireCondition(condition, message, status = 400) {
  if (!condition) fail(message, status);
}

export function snapshot(store) {
  const today = new Date().toISOString().slice(0, 10);
  if (store.day !== today) {
    store.day = today;
    store.account.dailyStaked = 0;
  }
  // Other players and their trades stay on the server; each player gets a
  // view of only their own account, picks and cards.
  const { players: _players, trades: _trades, ...own } = store;
  return { mode: store.nfl?.configured ? 'mixed' : 'simulation', ...own };
}

export function placePick(store, { gameId, team, stake } = {}) {
  snapshot(store);
  const game = store.games.find((item) => item.id === gameId);
  requireCondition(game, 'Game not found.', 404);
  requireCondition(game.status === 'scheduled', 'Picks are closed for this game.', 409);
  if (isFeedGame(game)) {
    requireCondition(store.nfl?.fetchedAt && !store.nfl.stale && Date.now() - Date.parse(store.nfl.fetchedAt) <= 120_000,
      'Fresh live scores are needed before accepting this pick. Try refreshing.', 409);
    requireCondition(Date.parse(game.kickoff) > Date.now(), 'Picks close at kickoff.', 409);
  }
  requireCondition(team === game.home || team === game.away, 'Choose a team in this game.');
  requireCondition(Number.isInteger(stake) && [50, 100, 250].includes(stake), 'Choose a stake of 50, 100, or 250 coins.');
  requireCondition(!store.picks.some((pick) => pick.gameId === gameId), 'You already picked this game.', 409);
  requireCondition(store.account.coins >= stake, 'Not enough virtual coins.');
  requireCondition(store.account.dailyStaked + stake <= store.account.dailyLimit, 'Daily stake limit reached.');
  const pick = { id: randomUUID(), gameId, team, stake, status: 'pending', payout: 0 };
  store.account.coins -= stake;
  store.account.dailyStaked += stake;
  store.picks.push(pick);
  return pick;
}

// Starts the demo over for another run-through. Live feed games and the feed
// status stay, but every pick, collectible and coin goes back to the start.
export function resetDemo(store) {
  const fresh = createStore();
  // Coins and limits start over, but the player keeps their name.
  store.account = { ...fresh.account, id: store.account.id, name: store.account.name };
  store.day = fresh.day;
  store.picks = [];
  store.collection = [];
  store.games = [...fresh.games, ...store.games.filter(isFeedGame)];
}

// Adds how many more wins in a row the player needs for the next streak card.
function streakProgress(picks) {
  const streaks = winStreaks(picks);
  return { ...streaks, winsToNextStreakCard: STREAK_REWARD_EVERY - (streaks.currentStreak % STREAK_REWARD_EVERY) };
}

// Adds a card to the collection with the next card number (1 for the first
// card ever earned), which the app shows like #001.
function addCard(store, card) {
  const serial = store.collection.reduce((top, item) => Math.max(top, item.serial ?? 0), 0) + 1;
  store.collection.push({ id: randomUUID(), serial, ...card });
}

/** The largest stake; winning a pick this big earns an Epic Big Call card. */
export const BIG_CALL_STAKE = 250;

/** Wins in a row needed for each bonus streak card. */
export const STREAK_REWARD_EVERY = 3;

/** Wins in a row for a Legendary Perfect Week card, given instead of a Hot Streak. */
export const PERFECT_WEEK_STREAK = 6;

// Every winning pick earns a Game Day card for the team that won. Each time the
// current win streak reaches another multiple of STREAK_REWARD_EVERY, the
// player also gets a rarer Hot Streak card, like a bonus for staying on a roll.
function rewardWin(store, pick, team) {
  addCard(store, { team, name: 'Game Day', position: 'Team collectible', rarity: 'Starter', pickId: pick.id });
  if (pick.stake >= BIG_CALL_STAKE) {
    addCard(store, { team, name: 'Big Call', position: `Won a ${pick.stake}-coin pick`, rarity: 'Epic', pickId: pick.id });
  }
  const { currentStreak } = winStreaks(store.picks);
  if (currentStreak > 0 && currentStreak % PERFECT_WEEK_STREAK === 0) {
    addCard(store, { team, name: 'Perfect Week', position: `${currentStreak} wins in a row`, rarity: 'Legendary', pickId: pick.id });
  } else if (currentStreak > 0 && currentStreak % STREAK_REWARD_EVERY === 0) {
    addCard(store, { team, name: 'Hot Streak', position: `${currentStreak} wins in a row`, rarity: 'Rare', pickId: pick.id });
  }
}

// Separate demo-only route drives a repeatable video; clients cannot choose a winner.
export function advanceDemo(store, gameId) {
  const game = store.games.find((item) => item.id === gameId);
  requireCondition(game, 'Game not found.', 404);
  requireCondition(!isFeedGame(game), 'Real games cannot be simulated.', 409);
  requireCondition(game.status !== 'final', 'This game has already finished.', 409);
  requireCondition(store.picks.some((pick) => pick.gameId === gameId), 'Make a pick before starting the simulation.', 409);
  const plan = SIMULATION[game.league ?? 'nfl'];
  if (game.status === 'scheduled') {
    const [awayScore, homeScore, clock, stage] = plan.live;
    Object.assign(game, { status: 'live', awayScore, homeScore, clock, label: `Simulation · ${stage}` });
    return;
  }
  const [awayScore, homeScore] = plan.final;
  Object.assign(game, { status: 'final', awayScore, homeScore, clock: null, label: 'Simulation · final' });
  for (const pick of store.picks.filter((item) => item.gameId === gameId && item.status === 'pending')) {
    pick.status = pick.team === game.home ? 'won' : 'lost';
    if (pick.status === 'won') {
      // Flat demo multiplier, not sportsbook odds. Return includes the original stake.
      pick.payout = pick.stake * 2;
      store.account.coins += pick.payout;
      rewardWin(store, pick, game.home);
    }
  }
}


// Merge provider records (any league) without dropping previously picked games outside the date window.
// [views] are every player whose picks should settle; by default just the store's own.
export function syncNfl(store, feed, views = [store]) {
  const { games, ...metadata } = feed;
  store.nfl = metadata;
  const incomingIds = new Set(games.map((game) => game.id));
  const picked = (id) => views.some((view) => view.picks.some((pick) => pick.gameId === id));
  store.games = store.games.filter((game) => !isFeedGame(game) || (!incomingIds.has(game.id) && picked(game.id)));
  store.games.push(...games);
  if (feed.stale) return;
  for (const game of games) {
    const final = game.status === 'final' && game.homeScore !== null && game.awayScore !== null;
    const refund = game.status === 'canceled' || game.status === 'abandoned' ||
      (final && game.homeScore === game.awayScore);
    if (!final && !refund) continue;
    const winner = game.homeScore > game.awayScore ? game.home : game.away;
    for (const view of views) {
      for (const pick of view.picks.filter((item) => item.gameId === game.id && item.status === 'pending')) {
        pick.status = refund ? 'refunded' : pick.team === winner ? 'won' : 'lost';
        pick.payout = refund ? pick.stake : pick.status === 'won' ? pick.stake * 2 : 0;
        view.account.coins += pick.payout;
        if (pick.status === 'won') rewardWin(view, pick, winner);
      }
    }
  }
}

// A read-only summary of the player's picks for a stats view. Coins counted
// here are virtual demo coins only.
export function summarizePicks(store) {
  const counts = { pending: 0, won: 0, lost: 0, refunded: 0 };
  let staked = 0;
  let returned = 0;
  for (const pick of store.picks) {
    counts[pick.status] = (counts[pick.status] ?? 0) + 1;
    if (pick.status === 'pending') continue;
    staked += pick.stake;
    returned += pick.payout;
  }
  const decided = counts.won + counts.lost;
  return {
    total: store.picks.length,
    ...counts,
    winRate: decided === 0 ? null : Math.round((counts.won / decided) * 100),
    net: returned - staked,
    ...streakProgress(store.picks),
  };
}

// Streaks follow the order picks were made; refunds and pending picks neither
// extend nor break a streak.
function winStreaks(picks) {
  let current = 0;
  let best = 0;
  for (const pick of picks) {
    if (pick.status === 'won') best = Math.max(best, ++current);
    else if (pick.status === 'lost') current = 0;
  }
  return { currentStreak: current, bestStreak: best };
}
