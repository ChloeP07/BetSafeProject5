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

The connected GitHub tools returned no push/pull-request workflow runs for `b0f45222d14796c10997e0b35cc3f278fd873edf`, no push runs for the previous UI commit `69e0f7bb5d375b606879bcc7b5a65e528e8f6017`, and no combined commit statuses for the latest commit.

Treat remote CI as **unverified**. These responses are not proof of a passing or failing run, or proof that no run exists outside the connector's returned results. Check the repository's Actions page and branch/commit before merging. No commit, push, rerun, or workflow dispatch was performed during this check.

## Remaining acceptance

- Run the latest APK on an Android device/emulator when available.
- Verify the intended physical phone's server connectivity and release behavior.
- Verify current remote server, Android, and iOS jobs before integration into main.
- Release signing, a production HTTPS backend, and release URLs remain separate work; this debug APK does not establish production readiness.

See [Current handoff](CURRENT_HANDOFF.md) for startup and feature verification.
