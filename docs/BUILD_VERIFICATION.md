# Local build verification

Checked December 2, 2026, on the user's integration branch at commit `b0f45222d14796c10997e0b35cc3f278fd873edf`.

## Latest Android debug APK

Command run successfully from the repository root:

```sh
flutter build apk --debug --no-pub
```

Output: `build/app/outputs/flutter-apk/app-debug.apk` (about 182 MB). This is a local debug build, not a store release or a downloaded CI artifact. Build outputs remain ignored by Git.

Inspected the packaged manifest using Android SDK `aapt`:

- App label: BetSafe
- Application ID: `com.example.betsafeproject5`
- Version: `1.0.0` (code 1)
- Minimum SDK: 24; target SDK: 36
- Internet permission is present
- SHA-256: `e5eef63af03dab4ea5018f34b63c42ca6ba40bca4f1377645565547ff216b5a5`

The checksum applies only to this exact build. Rebuilding may produce a different checksum.

The APK includes the simplified weekly Games UI. This build check does not establish that the latest UI has been manually exercised on an Android device. The latest manual preview used the iPhone simulator; a prior Android runtime check predates this layout.

## Remote CI status

Follow-up checked December 2, 2026, using GitHub's public REST API because the connected tools returned incomplete results.

- Run [46938004239](https://github.com/ChloeP07/BetSafeProject5/actions/runs/46938004239) passed all three jobs: server, Android, and iOS. It tested commit `271f037af62840f4178573c3b9cba2e6250a46ad` on this branch, before the simplified weekly layout.
- The branch's current remote head is `77dce0b41f543cb88f4f5d6c0dbb5e2fb0a280ba`. The API returned zero workflow runs for that exact SHA. Its remote CI remains **unverified**; the earlier success does not validate this revision.
- The `Build and test` workflow is active and configured for push, pull request, and manual dispatch, with no branch filters. The cause of the missing current run was not established.
- Manual dispatch could not be completed because the browser was signed out of GitHub. No commit, push, rerun, or workflow dispatch was performed.

To verify the current revision, sign in and open [Build and test](https://github.com/ChloeP07/BetSafeProject5/actions/workflows/build.yml), choose **Run workflow**, select `codex/picks-collection-results-ui`, and run it. Confirm the resulting run tests the intended latest SHA and that server, Android, and iOS all pass before merging.

## Remaining acceptance

- Run the latest APK on an Android device/emulator when available.
- Verify the intended physical phone's server connectivity and release behavior.
- Verify current remote server, Android, and iOS jobs before integration into main.
- Release signing, a production HTTPS backend, and release URLs remain separate work; this debug APK does not establish production readiness.

See [Current handoff](CURRENT_HANDOFF.md) for startup and feature verification.
