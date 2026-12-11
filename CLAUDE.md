# finante_app — instructions for Claude

Personal finance app in Flutter: Windows (PC = database + sync server) and
Android (phone = notification reader + sync client). UI text is Romanian.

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
- Windows: the CI signs with a self-signed certificate, so **Smart App Control
  blocks the installer** on PCs where it is On (the user's PC is one). Two
  ways out, both described in README ("Windows: Smart App Control"): the
  Microsoft Store (free; set the `MSIX_*` repository variables and release.yml
  builds the `store-msix` artifact, which the Store signs), or a publicly
  trusted certificate via the `WINDOWS_PFX_B64` / `WINDOWS_PFX_PASSWORD`
  secrets (only if the certificate can be exported as PFX).
- Phone ↔ PC sync is HTTPS only. The PC's self-signed certificate (generated
  once, stored in the database) is pinned by the phone: fingerprint from the
  QR code, or learned after checking the HMAC proof from `/health`
  (`lib/core/sync/sync_security.dart`). The token is sent only after that
  check. Never add a plain-HTTP fallback or accept an unpinned certificate.
  The PC in turn checks the phone on every sync: the phone signs a fresh
  `/challenge` with its device key (registered via `/pair`, only while the QR
  code is shown) and gets a 10-minute session; `/sync/*` accepts only that
  session, never the pairing token.
- Sync conflicts don't depend on device clocks: phone edits are stamped in PC
  time (offset measured at each sync) and always after the version they
  replace (`AppDatabase.editStamp`).
- In-app updates read GitHub Releases (`lib/features/update/`); CI passes
  `--dart-define=FINANTE_BUILD/FINANTE_VERSION`, and the tag must stay
  `v<version>.<run number>`. ML Kit (text, barcode) comes from Google Play
  Services, not the APK.
- Branches and pull requests are checked by `.github/workflows/ci.yml`
  (throwaway keys, publishes nothing). Any push to `main` publishes a release
  that the user installs, so changes go through a branch first.
- Commit messages and PR descriptions in **English**.
- maib statement semantics (checked against real statements' running
  balances): the ieșiri/intrări column already includes the commission; the
  comision column is only the fee part. A trailing "Tranzacții în procesare"
  table has pending card payments (one date, no balance). The parser checks
  its sums against "Total ieșiri/intrări" and warns on a mismatch.
- Never commit real bank statements or personal data (IBAN, account and card
  numbers). Tests use the synthetic statement in `test/helpers/fake_maib_pdf.dart`.

## Commands
- `flutter pub get && dart run build_runner build --delete-conflicting-outputs`
- `flutter analyze && flutter test` must pass before pushing.
