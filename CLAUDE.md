# finante_app — instructions for Claude

Personal finance app in Flutter: Windows (PC = database + sync server) and
Android (phone = notification reader + sync client). UI text is Romanian.
The app opens on a hub (`lib/features/home/hub_screen.dart`) with two modules:
Finanțe and Alimentație (`lib/features/nutrition/`: calorie log, weight,
advice). The built-in food catalog is `assets/foods_ro.json` (not in the DB);
user foods, food entries, weights and the profile are synced tables.

## Mandatory rules
- **Signed, installable builds only.** Follow the skill
  `.claude/skills/flutter-signed-release` for every build that reaches the
  user: release-keystore-signed APK (v2+v3, verified), signed Windows installer
  with Desktop shortcut and icon, smoke-tested on CI, published as the latest
  GitHub release by `.github/workflows/release.yml` (runs on every push to main).
- Download links (latest release):
  - https://github.com/DiziDoc1/finante_app/releases/latest/download/Finante.apk
  - https://github.com/DiziDoc1/finante_app/releases/latest/download/Finante-Setup.exe
- Signing keys live in the private draft release `signing-keys`; never commit
  keys or passwords, never delete that draft.
- Windows: the CI signs with a self-signed certificate until a publicly
  trusted code-signing certificate is added as the `WINDOWS_PFX_B64` /
  `WINDOWS_PFX_PASSWORD` repository secrets. Until then **Smart App Control
  blocks the installer** on PCs where it is On (the user's PC is one).
  A locally built (unsigned) exe never updates itself: the in-app updater
  only runs an installer with the same signer, and otherwise shows the
  downloaded installer for a manual run. Don't leave a local build installed.
- UI motion goes through `lib/ui/motion.dart` (durations, `motionDuration`
  honours system "remove animations"); don't hard-code durations elsewhere.
- Commit messages and PR descriptions in **English**.
- Never commit real bank statements or personal data (IBAN, account and card
  numbers). Tests use the synthetic statement in `test/helpers/fake_maib_pdf.dart`.
- Notification privacy: only tracked packages are read; one-time codes are
  dropped natively (`BankNotificationListener.isSecretCode`, mirrored by
  `isSecretCode` in `notification_parser.dart`: keep both in sync); non-payment
  notifications keep only a sha1 fingerprint; diagnostic mode lasts 30 minutes.
- Sync is HTTPS with a pinned self-signed certificate and per-phone EC keys
  (`lib/core/sync/sync_security.dart`); never reintroduce plain HTTP or
  `usesCleartextTraffic`. GitHub Actions are pinned to commit SHAs.

## Commands
- `flutter pub get && dart run build_runner build --delete-conflicting-outputs`
- `flutter analyze && flutter test` must pass before pushing.
