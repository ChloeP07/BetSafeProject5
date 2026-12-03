import { snapshot } from './store.js';
import { DEMO_PLAYER, playerView } from './players.js';

/** Everyone who can trade: the shared demo player and each signed-in player. */
function everyone(store) {
  return [
    { id: DEMO_PLAYER, name: store.account.name, cards: store.collection },
    ...Object.entries(store.players ?? {}).map(([id, player]) =>
      ({ id, name: player.account.name, cards: player.collection })),
  ];
}

/**
 * What one player's app shows: their own state, the other players and their
 * cards to trade for, and the open trade offers they are part of.
 */
export function stateFor(store, playerId) {
  const me = playerId || DEMO_PLAYER;
  const players = everyone(store);
  const nameOf = (id) => players.find((player) => player.id === id)?.name ?? 'Unknown player';
  const cardOf = (id) => players.flatMap((player) => player.cards).find((card) => card.id === id) ?? null;
  return {
    ...snapshot(playerView(store, me)),
    playerId: me,
    traders: players.filter((player) => player.id !== me),
    trades: (store.trades ?? [])
      .filter((trade) => trade.status === 'pending' && (trade.from === me || trade.to === me))
      .map((trade) => ({
        id: trade.id,
        direction: trade.from === me ? 'outgoing' : 'incoming',
        otherPlayer: nameOf(trade.from === me ? trade.to : trade.from),
        offerCard: cardOf(trade.offerCardId),
        wantCard: cardOf(trade.wantCardId),
      })),
  };
}
