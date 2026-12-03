# BetSafe API contract

Base URL: `http://127.0.0.1:3000` locally. JSON bodies. Players sign in by name only (no passwords); requests without a player use the shared demo account. State is in memory and resets on server restart. Routes are for local development.

Send the signed-in player's id in an `X-Player-Id` header on every request. With no header the request is for the shared `demo` player, so older clients keep working. An unknown id answers 401 so the app can sign in again by name.

| Method | Route | Body | Response |
| --- | --- | --- | --- |
| GET | `/health` | — | `{status, service, mode}` |
| GET | `/api/state` | — | Full snapshot |
| POST | `/api/players` | `{name}` | 201, that player's snapshot (creates them the first time) |
| GET | `/api/stats` | — | Pick counts, win rate, net coins, streaks, `winsToNextStreakCard` |
| POST | `/api/picks` | `{gameId, team, stake}` | 201, full snapshot |
| POST | `/api/demo/games/:id/advance` | `{}` | Full snapshot; scheduled → live → final |
| POST | `/api/demo/reset` | `{}` | The player's snapshot, started over (keeps their name) |
| POST | `/api/trades` | `{toPlayerId, offerCardId, wantCardId}` | 201, snapshot with the new offer |
| POST | `/api/trades/:id/accept` | `{}` | Snapshot; the two cards are swapped (only the player offered) |
| POST | `/api/trades/:id/decline` | `{}` | Snapshot (only the player offered) |
| POST | `/api/trades/:id/cancel` | `{}` | Snapshot (only the player who offered) |

Snapshot:

```json
{
  "mode": "simulation",
  "day": "2026-11-04",
  "account": {"id": "demo", "name": "Demo player", "coins": 1000, "dailyLimit": 500, "dailyStaked": 0},
  "games": [{"id": "demo-1", "away": "Kansas City Chiefs", "home": "Buffalo Bills", "label": "Demo matchup", "status": "scheduled", "awayScore": 0, "homeScore": 0}],
  "picks": [],
  "collection": []
}
```

A pick has `id`, `gameId`, `team`, `stake`, `status` (`pending`, `won`, `lost`, `refunded`) and `payout`. Payout is total coins returned, including stake. A collectible has `id`, `serial` (its number in the order earned), `team`, `name`, `position` (how it was earned), `rarity` (`Starter`, `Rare`, `Epic`, `Legendary`) and `pickId`.

The snapshot also has `playerId`, `traders` (every other player as `{id, name, cards}`) and `trades` (open offers this player is part of, as `{id, direction: "incoming" | "outgoing", otherPlayer, offerCard, wantCard}`). Other players' accounts and picks are never sent.

Trades: a player offers one of their own cards for one of another player's. Nothing moves until the other player accepts; the server checks both cards are still owned at that moment and cancels the trade if not. A card can be in only one open offer.

Pick validation: existing scheduled game, matching team, integer stake 50/100/250, one pick per game, enough balance, at most 500 coins staked per UTC day. Stake is debited immediately. Server-owned demo payout is 2× on wins; no client-supplied multiplier or payout is accepted. Home team wins fixtures; each final is settled once. Demo controls can be disabled using `DEMO_CONTROLS=false`.

Errors: JSON `{ "error": "Readable message" }`. 400 invalid input, 401 unknown player, 403 not your trade to answer, 404 missing route/game/trade, 409 duplicate/closed operation, 500 unexpected failure. Flutter displays server messages and allows recovery. GET state is the refresh operation.

## Live sports integration

`SCORES_PROVIDER=espn` (default) uses the current ESPN scoreboard integration. Supported league IDs are `nfl`, `nba`, `nhl`, `mlb`, `ncaaf` (FBS football), `ncaam`, and `ncaaw` (Division I basketball). The alternative `balldontlie` provider is NFL-only and requires `BALLDONTLIE_API_KEY` in `server/.env`. `off` disables real feeds. Do not put private provider keys in Flutter.

GET `/api/state` returns mode `mixed` when a feed is configured. The legacy `nfl` metadata property now covers all configured leagues: `{configured, source, leagues?, fetchedAt, stale, error, refreshSeconds}`. This name is retained for compatibility.

### Game fields

- `id`: stable provider-qualified game ID: `espn-<league>-<eventId>`, `bdl-<id>`, or a demo fixture ID.
- `source`: `espn` or `balldontlie` for connected games. Fixtures omit it; Flutter maps omission to `simulation`. In Flutter, only `source == simulation` identifies a demo.
- `league`: one of the IDs above; older NFL records without it default to NFL in Flutter.
- `home`, `away`, `homeAbbreviation`, `awayAbbreviation`: team display names and codes.
- `homeTeamId`, `awayTeamId`: provider team IDs when supplied; league qualification is required. Existing NFL favorites retain abbreviation-based IDs for compatibility.
- `homeLogoUrl`, `awayLogoUrl`: optional logo URLs; the UI falls back when missing or unavailable.
- `homeColor`, `awayColor`, `homeAltColor`, `awayAltColor`: optional hex team colors from the multisport feed.
- `kickoff`: ISO timestamp for real games. The UI converts it to local time; picks close at kickoff on the server.
- `homeScore`, `awayScore`: nullable nonnegative integer scores. Missing scores are not zero.
- `status`: scheduled/live/final/postponed/canceled/delayed/suspended/abandoned/unknown.
- `clock`: optional provider display text for live multisport games, including quarters, halves, overtime, or baseball innings.
- `statusDetail`: optional BALLDONTLIE status description. Flutter extracts recognizable NFL timing when present; missing timing falls back to an in-progress label.
- `label`: display context, including explicit simulation labels for demos.

Clocks are provider snapshots, not locally decremented countdowns. Final games do not display leftover live timing. Team logos, source details, and display text never determine pick validation or payouts.

### Refresh and settlement

Real picks use POST `/api/picks`. The server refreshes its shared cache before validating a real pick, requires fresh scores and a future kickoff, and applies once-only final settlement or tie/cancellation refunds in the shared in-memory account. Pick status may also be `refunded`, with payout equal to the original stake. Real games are rejected by the demo-advance route.

Feed refreshes reuse per-day caches; recent/live days refresh about once a minute and farther schedule days about every 15 minutes. Failures retain available cached records and set `nfl.stale`/`nfl.error`. Client request failures likewise retain the last successfully loaded state. No fake real scores are substituted.

### Local favorites

Favorites are not API/account records. `FavoriteTeamsStore` saves them through device preferences under `betsafe.favorite_teams.v1`. Identity is `league:teamId`; display-name changes do not create duplicates. They survive an app restart on that installation but do not sync to other phones. Removing a favorite does not cancel a pick or alter coins.

See [Current handoff](CURRENT_HANDOFF.md) for current UI navigation, startup, verification, and known limits.
