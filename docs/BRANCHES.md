# Team branches and handoff

See [Current handoff](CURRENT_HANDOFF.md) first. The table below records the original role branch names. Always check the actual assigned integration branch; do not assume this checkout is on setup-integration.

| Owner | Branch | Main files |
| --- | --- | --- |
| You | `setup-integration` | Navigation, theme/shared widgets, CI, setup and integration docs |
| Member 2 | `games-picks` | Games/pick screens |
| Member 3 | `server-nfl-data` | Server, database, sports provider, API contract |
| Member 4 | `game-results` | Game progress, results, score refresh; coordinate settlement with Member 3 |
| Member 5 | `collection-demo` | Collection, card details, reward presentation |

These were the initial local role branches. Their existence, remote publication, and merge status must be checked with Git. The current UI/integration work has continued on the user’s assigned feature branch.

## Each teammate starts here

Clone the repository and install Flutter plus Node.js 24. Install Android Studio and an emulator. From the repository root:

```sh
npm run setup
```

In one terminal run `npm run server`. In another, run `flutter devices`, then `flutter run -d <device-id>`. The Android emulator uses the server at 10.0.2.2:3000 automatically.

If their role branch has not been pushed to GitHub, create it locally after cloning:

```sh
git switch main
git pull --ff-only
git switch -c games-picks
```

Replace games-picks with the teammate's assigned branch. If the branch already exists remotely, use `git fetch origin`, then `git switch --track origin/games-picks` instead. Do not run the create command again for an existing local branch: switch to it instead.

## Publishing branches (you handle this)

Check whether your assigned branch already has a remote. After reviewing and committing your changes, publish that branch (the command below is an example for setup-integration):

```sh
git push -u origin setup-integration
```

Each teammate can publish their own branch using the same command with their branch name. No need to publish everyone else's branch yourself. Open a pull request into main, use the provided PR checklist, and have another teammate review it before merging.

## Keep integration manageable

- Run `npm run check` before handing work over.
- Coordinate changes to shared models, theme, navigation, API client, and API response fields.
- Do not keep separate coin balances in widgets; the server owns them.
- Keep the demo simulation available for the video when no NFL game is live.
- Commit only your reviewed files. Do not commit node_modules, build outputs, or .env.
- Once a foundation change is merged into main, commit your feature work and merge origin/main into your branch; resolve shared-file conflicts together.

## Your current setup responsibilities

- [x] Shared foundation, navigation, styling, server startup and API contract
- [x] Android APK build and emulator preview verified
- [x] Local branches and ownership defined
- [x] Root-level setup/check/server commands and PR handoff checklist
- [x] One-command Android launcher with emulator selection and server health check
- [x] Verify baseline main CI (server, Android, iOS all succeeded)
- [x] Publish NFL integration and verify all three CI jobs (also integrated into main)
- [ ] Verify the latest integration branch is published and its current CI checks pass
- [ ] Confirm every teammate can run the app and server
- [ ] Integrate reviewed feature branches into main
- [x] Verify iPhone simulator runtime, favorites persistence, and connection recovery
- [ ] Verify the latest layout on Android and the intended physical phone
- [ ] Confirm final due date and coordinate final acceptance with the chosen presenter

Baseline verification: [successful workflow run](https://github.com/ChloeP07/BetSafeProject5/actions/runs/41811150109) for commit b9bfbb1. This verifies the pushed foundation; new branch-only changes still need to be committed/pushed by you before remote CI can check them.

See SETUP_HANDOFF.md for the final setup checklist and remaining team coordination. Presentation is a shared assignment, separate from collectible development.
