import { createStore, isFeedGame } from './store.js';

/** The player everyone shares when they have not signed in with a name. */
export const DEMO_PLAYER = 'demo';

function fail(message, status = 400) {
  throw Object.assign(new Error(message), { status });
}

/** A player's id from their name: lower case, spaces as dashes. */
export const playerIdFor = (name) => name.trim().toLowerCase().replace(/\s+/g, '-');

/**
 * Signs a player in by name, creating them the first time. Signing in again
 * with the same name returns the same player, so there is no password: this
 * is a classroom demo with virtual coins, not a real account system.
 */
export function signIn(store, rawName) {
  const name = typeof rawName === 'string' ? rawName.trim().replace(/\s+/g, ' ') : '';
  if (name.length < 2 || name.length > 20) fail('Use a name from 2 to 20 characters.');
  if (!/^[A-Za-z0-9 ]+$/.test(name)) fail('Use only letters, numbers and spaces in your name.');
  const id = playerIdFor(name);
  if (id === DEMO_PLAYER) fail('That name is taken. Try another.', 409);
  store.players ??= {};
  if (!store.players[id]) {
    const fresh = createStore();
    store.players[id] = {
      day: fresh.day,
      account: { ...fresh.account, id, name },
      demoGames: fresh.games,
      picks: [],
      collection: [],
    };
  }
  return { id, name: store.players[id].account.name };
}

/**
 * The store as one player sees it: their own account, picks, cards and demo
 * games, with live feed games shared by everyone. The store functions work
 * on a view exactly as they do on the store itself.
 */
export function playerView(store, id) {
  if (!id || id === DEMO_PLAYER) return store;
  const player = store.players?.[id];
  if (!player) fail('Player not found. Sign in again.', 401);
  return {
    get day() { return player.day; },
    set day(value) { player.day = value; },
    get account() { return player.account; },
    set account(value) { player.account = value; },
    get picks() { return player.picks; },
    set picks(value) { player.picks = value; },
    get collection() { return player.collection; },
    set collection(value) { player.collection = value; },
    get games() { return [...player.demoGames, ...store.games.filter(isFeedGame)]; },
    set games(value) { player.demoGames = value.filter((game) => !isFeedGame(game)); },
    get nfl() { return store.nfl; },
  };
}

/** Every player's view, the shared demo player first. */
export function allViews(store) {
  return [store, ...Object.keys(store.players ?? {}).map((id) => playerView(store, id))];
}
