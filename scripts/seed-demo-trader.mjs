// Gives the local server a second player, Chloe, with two cards, so the
// demo can show a trade. Uses only the public routes. Run while the server
// is up: node scripts/seed-demo-trader.mjs
const base = process.env.BETSAFE_URL ?? 'http://127.0.0.1:3000';
const as = (player) => ({ 'Content-Type': 'application/json', 'X-Player-Id': player });
const post = (path, body, player) => fetch(base + path, {
  method: 'POST', headers: as(player), body: JSON.stringify(body ?? {}),
}).then((response) => response.json());

await post('/api/players', { name: 'Chloe' });
for (const [gameId, team] of [['demo-4', 'Los Angeles Lakers'], ['demo-5', 'Boston Bruins']]) {
  await post('/api/picks', { gameId, team, stake: 50 }, 'chloe');
  await post(`/api/demo/games/${gameId}/advance`, {}, 'chloe');
  await post(`/api/demo/games/${gameId}/advance`, {}, 'chloe');
}
const chloe = await (await fetch(`${base}/api/state`, { headers: as('chloe') })).json();
console.log('Chloe has:', chloe.collection.map((card) => `${card.rarity} ${card.name}, ${card.team}`).join('; '));
