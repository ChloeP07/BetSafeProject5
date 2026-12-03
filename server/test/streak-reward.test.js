import test from 'node:test';
import assert from 'node:assert/strict';
import { createStore, placePick, advanceDemo, syncNfl, STREAK_REWARD_EVERY } from '../src/store.js';

// Demo home teams always win, so picking the home team is a guaranteed win.
const HOME = { 'demo-1': 'Buffalo Bills', 'demo-2': 'Philadelphia Eagles', 'demo-3': 'Chicago Bears' };
const AWAY = { 'demo-1': 'Kansas City Chiefs', 'demo-2': 'Dallas Cowboys', 'demo-3': 'Green Bay Packers' };

function play(store, gameId, team) {
  placePick(store, { gameId, team, stake: 50 });
  advanceDemo(store, gameId);
  advanceDemo(store, gameId);
}

const streakCards = (store) => store.collection.filter((card) => card.name === 'Hot Streak');

test('a streak card needs three wins in a row', () => {
  assert.equal(STREAK_REWARD_EVERY, 3);
});

test('two wins earn Game Day cards but no streak card', () => {
  const store = createStore();
  play(store, 'demo-1', HOME['demo-1']);
  play(store, 'demo-2', HOME['demo-2']);
  assert.equal(store.collection.length, 2);
  assert.equal(streakCards(store).length, 0);
});

test('three wins in a row add one Rare Hot Streak card', () => {
  const store = createStore();
  for (const id of ['demo-1', 'demo-2', 'demo-3']) play(store, id, HOME[id]);
  const [card] = streakCards(store);
  assert.equal(streakCards(store).length, 1);
  assert.equal(card.rarity, 'Rare');
  assert.equal(card.team, 'Chicago Bears');
  assert.equal(card.position, '3 wins in a row');
  assert.equal(card.pickId, store.picks.at(-1).id);
});

test('a loss in the middle means no streak card', () => {
  const store = createStore();
  play(store, 'demo-1', HOME['demo-1']);
  play(store, 'demo-2', AWAY['demo-2']);
  play(store, 'demo-3', HOME['demo-3']);
  assert.equal(streakCards(store).length, 0);
});

test('live feed wins count toward a streak card too', () => {
  const store = createStore();
  const fresh = { configured: true, stale: false, fetchedAt: new Date().toISOString() };
  const games = [1, 2, 3].map((n) => ({
    id: `feed-${n}`, source: 'espn', league: 'nfl', status: 'final',
    home: `Home ${n}`, away: `Away ${n}`, homeScore: 21, awayScore: 7,
  }));
  store.picks.push(...games.map((game) => ({ id: `p${game.id}`, gameId: game.id, team: game.home,
    stake: 50, status: 'pending', payout: 0 })));
  syncNfl(store, { ...fresh, games });
  assert.equal(store.collection.filter((card) => card.name === 'Game Day').length, 3);
  assert.equal(streakCards(store).length, 1);
});

test('a refund between wins keeps the streak going', () => {
  const store = createStore();
  const fresh = { configured: true, stale: false, fetchedAt: new Date().toISOString() };
  const game = (n, homeScore, awayScore, status = 'final') => ({ id: `feed-${n}`, source: 'espn',
    league: 'nfl', status, home: `Home ${n}`, away: `Away ${n}`, homeScore, awayScore });
  const games = [game(1, 21, 7), game(2, null, null, 'canceled'), game(3, 14, 3), game(4, 10, 0)];
  store.picks.push(...games.map((item) => ({ id: `p${item.id}`, gameId: item.id, team: item.home,
    stake: 50, status: 'pending', payout: 0 })));
  syncNfl(store, { ...fresh, games });
  assert.equal(store.picks[1].status, 'refunded');
  assert.equal(streakCards(store).length, 1);
});

test('six wins in a row earn a Hot Streak and then a Legendary Perfect Week', () => {
  const store = createStore();
  const fresh = { configured: true, stale: false, fetchedAt: new Date().toISOString() };
  const games = [1, 2, 3, 4, 5, 6].map((n) => ({ id: `feed-${n}`, source: 'espn', league: 'nfl',
    status: 'final', home: `Home ${n}`, away: `Away ${n}`, homeScore: 3, awayScore: 0 }));
  store.picks.push(...games.map((item) => ({ id: `p${item.id}`, gameId: item.id, team: item.home,
    stake: 50, status: 'pending', payout: 0 })));
  syncNfl(store, { ...fresh, games });
  assert.deepEqual(streakCards(store).map((card) => card.position), ['3 wins in a row']);
  const [legend] = store.collection.filter((card) => card.name === 'Perfect Week');
  assert.equal(legend.rarity, 'Legendary');
  assert.equal(legend.position, '6 wins in a row');
});
