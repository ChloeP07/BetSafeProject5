# Current app handoff

Updated December 2, 2026. This describes the integrated feature branch, not a verified deployment or a new main-branch/CI result. Check `git branch --show-current` before working.

## Start the app

From the repository root:

```sh
npm run setup
npm run server
```

Keep the server terminal open. In a second terminal:

```sh
flutter devices
flutter run -d <device-id>
```

Use the ID reported by Flutter. The iPhone simulator reaches `http://localhost:3000`; Android emulators use `http://10.0.2.2:3000`. Physical phones need a reachable server address, `HOST=0.0.0.0` on a trusted network, and an `API_BASE_URL` build setting pointing to the Mac. `localhost` on a physical phone refers to the phone itself.

The default `SCORES_PROVIDER=espn` requires no API key in the current implementation. It supplies NFL, NBA, NHL, MLB, FBS college football, and Division I men's/women's basketball. `SCORES_PROVIDER=balldontlie` selects the alternative NFL-only integration and needs a server-side key. `SCORES_PROVIDER=off` keeps simulations only. Keep secrets in the ignored `server/.env` file.

## Where features live

- **Games:** choose a league, then a day in the Monday–Sunday row. Week arrows change the displayed week. Only games on the selected day appear; there is no separate featured game from another day.
- **Empty days:** “No games on Wednesday,” for example. “View next NFL game” selects the next available scheduled game's day, respecting the current league and My teams filter. The link is omitted when the loaded schedule has no later scheduled game.
- **Search:** open the search icon and enter a team name or abbreviation. Name fragments can be entered in any order. Switching league or day keeps the query. Closing search clears it.
- **Game status:** use the filter icon beside team search to show games open for picks, live, waiting for an update, or finished. The menu works with the current league, date, team search, and favorites. Choose Any status to see every status again.
- **All games / My teams:** My teams filters games involving either saved team. It does not place a pick.
- **Favorites:** open the avatar/profile menu → Favorite teams. Teams are grouped by league, searchable, and can be limited to Saved only. The same school can be saved separately for football, men's basketball, and women's basketball.
- **Favorite-team availability:** the full NFL list is built in. Other leagues list teams from recent/upcoming loaded games; saved teams remain manageable after leaving that window. This is not a complete college-team directory.
- **Demo games:** choose it in the league selector or profile menu. The currently selected league still applies; choose Football · NFL first for the Bills demonstration below. College leagues do not yet have demo fixtures.
- **My picks / Collection:** the bottom navigation opens pick history/results and earned collectibles.

Brown glass, yellow accents, team logos, reduced-motion support, and the existing server-owned pick flow are retained. Missing logos fall back to team initials.

## Verification completed locally

- Analysis passed and the 310-test Flutter regression suite passed for the simplified layout; final focused layout checks also passed.
- The iPhone simulator build and Games preview were run. Automated checks cover all weekdays, empty days, next-game navigation, week/year boundaries, large text, search, favorites, pick submission, and refresh recovery.
- Earlier simulator testing verified favorites after fully closing/reopening the app and reconnection after stopping/restarting the local server.
- Real professional and college schedules were loaded. College score/clock changes were observed. This does not establish an actual in-progress NFL-game check.
- The latest Android debug APK built successfully, and its packaged metadata/Internet permission were checked. Manual Android runtime testing of this layout remains pending. See [Build verification](BUILD_VERIFICATION.md) for the artifact, checksum, and CI limitation.

Run the current checks yourself before handing off changes:

```sh
npm run check
```

Local checks do not prove a fresh GitHub Actions run, production deployment, or physical-phone acceptance.

## Repeatable demonstration

Use a fresh disposable server session if a clean account is needed; restarting resets everyone's shared demo account.

1. Choose Football · NFL, then Demo games in the selector.
2. Open Chiefs/Bills, choose Buffalo Bills, and stake 100 virtual coins.
3. Confirm the pick: balance 900, daily allowance 400 remaining.
4. Start and finish the simulation from game details.
5. Confirm the win returns 200 coins (balance 1,100), then open Collection.
6. Refresh and verify no duplicate payout or collectible.

Clearly describe simulation scores as simulated. The presenter may be anyone with a clear microphone and confidence presenting. Follow the assignment's narrated MP4 limit of 90 seconds; verify the actual submission deadline separately.

## Remaining integration/release work

- Obtain teammate startup confirmations; do not assume everyone can run the project.
- Review/publish the agreed integration branch, check current CI, and review before merging into main.
- Recheck the newest layout on Android and the intended physical phone.
- Verify an actual live NFL game if that acceptance item is still required.
- Coordinate persistent accounts/picks/collectibles with the server owner. Favorites are local device preferences; they do not sync between devices.
- Agree on final deployment, HTTPS URLs, final rubric/deadline, and recording/submission ownership.

The server still uses one shared in-memory account. Restarting clears coins, picks, and collectibles, but does not clear device-local favorites. Live scores/clocks are provider snapshots, not a continuously running local game clock. The ESPN integration uses public, undocumented endpoints; production access/terms and reliability require a separate review.
