import { randomUUID } from 'node:crypto';
import { DEMO_PLAYER, playerView } from './players.js';

function fail(message, status = 400) {
  throw Object.assign(new Error(message), { status });
}

const ownedCard = (view, cardId) => view.collection.find((card) => card.id === cardId);

/**
 * Offers one of [fromId]'s cards for one of [toPlayerId]'s. Nothing moves
 * until the other player accepts.
 */
export function offerTrade(store, fromId, { toPlayerId, offerCardId, wantCardId } = {}) {
  const from = fromId ?? DEMO_PLAYER;
  if (typeof toPlayerId !== 'string' || toPlayerId === from) fail('Choose another player to trade with.');
  const to = playerView(store, toPlayerId);
  if (!ownedCard(playerView(store, from), offerCardId)) fail('Choose one of your cards to offer.');
  if (!ownedCard(to, wantCardId)) fail('Choose one of their cards to ask for.');
  store.trades ??= [];
  const pendingWithCard = store.trades.some((trade) => trade.status === 'pending' &&
    [trade.offerCardId, trade.wantCardId].includes(offerCardId));
  if (pendingWithCard) fail('That card is already in another trade offer.', 409);
  const trade = { id: randomUUID(), from, to: toPlayerId, offerCardId, wantCardId, status: 'pending' };
  store.trades.push(trade);
  return trade;
}

function pendingTrade(store, tradeId) {
  const trade = store.trades?.find((item) => item.id === tradeId);
  if (!trade) fail('Trade not found.', 404);
  if (trade.status !== 'pending') fail('This trade is already finished.', 409);
  return trade;
}

/** The player who was offered the trade swaps the two cards. */
export function acceptTrade(store, playerId, tradeId) {
  const trade = pendingTrade(store, tradeId);
  if (trade.to !== (playerId ?? DEMO_PLAYER)) fail('Only the player offered this trade can accept it.', 403);
  const from = playerView(store, trade.from);
  const to = playerView(store, trade.to);
  const offered = ownedCard(from, trade.offerCardId);
  const wanted = ownedCard(to, trade.wantCardId);
  if (!offered || !wanted) {
    trade.status = 'canceled';
    fail('One of these cards is no longer available, so the trade was canceled.', 409);
  }
  from.collection = from.collection.filter((card) => card !== offered);
  to.collection = to.collection.filter((card) => card !== wanted);
  from.collection.push(wanted);
  to.collection.push(offered);
  trade.status = 'accepted';
  return trade;
}

/** The player offered the trade turns it down. */
export function declineTrade(store, playerId, tradeId) {
  const trade = pendingTrade(store, tradeId);
  if (trade.to !== (playerId ?? DEMO_PLAYER)) fail('Only the player offered this trade can decline it.', 403);
  trade.status = 'declined';
  return trade;
}

/** The player who made the offer takes it back. */
export function cancelTrade(store, playerId, tradeId) {
  const trade = pendingTrade(store, tradeId);
  if (trade.from !== (playerId ?? DEMO_PLAYER)) fail('Only the player who offered this trade can cancel it.', 403);
  trade.status = 'canceled';
  return trade;
}
