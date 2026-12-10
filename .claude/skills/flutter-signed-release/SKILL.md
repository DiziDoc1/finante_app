---
name: flutter-signed-release
description: Use for any Flutter app (Windows desktop and/or Android) whenever building, packaging, releasing or sharing it, or when the user cannot install or open it. Ensures every build that reaches the user is properly signed, verified, has the app icon, installs with a desktop shortcut, and is published with stable download links.
---

# Rule: every Flutter app ships signed, verified and installable

A build is never handed to the user (file, link or release) unless all of the
following hold. If one cannot be met, say so plainly before delivering.

## Android
- Release builds are signed with a dedicated **release keystore** (RSA 4096,
  validity ≥ 25 years), never the debug key. Gradle must refuse to fall back
  to the debug key on CI (`CI` env set).
- Signature schemes v2 + v3 enabled (v1 too if minSdk < 24).
- Verify before delivery: `apksigner verify --verbose --print-certs` must show
  v2 and v3 `true` and must not contain `CN=Android Debug`.
- Ship a universal APK (all ABIs) unless the user asks for a smaller one.
- The keystore never goes into git (`*.jks`, `key.properties` in .gitignore).
  Keep it in one durable private place (repository secrets, or a private
  draft release named `signing-keys`) and tell the user to keep a backup:
  losing it means updates can no longer install over the old app.

## Windows
- Ship an **installer** (Inno Setup, per-user; the only elevation is an
  optional task that adds a scoped firewall rule) that installs the app,
  creates a **Desktop shortcut** and a Start-menu entry with the app icon, and
  can start the app at the end. Never ask the user to build from source.
- Sign every `.exe`/`.dll` and the installer with `signtool` (SHA-256, RFC 3161
  timestamp). Verify with `signtool verify /pa` and
  `Get-AuthenticodeSignature` (status `Valid`, timestamp present).
- Use a publicly trusted code-signing certificate (Azure Artifact/Trusted
  Signing, Certum, Sectigo, DigiCert...) supplied via repository secrets
  (`WINDOWS_PFX_B64`, `WINDOWS_PFX_PASSWORD`). Only that passes **Smart App
  Control**: on PCs where it is On, unsigned or self-signed installers and
  exes are blocked outright, with no "Run anyway". A self-signed certificate
  is only a fallback for PCs without Smart App Control (SmartScreen then
  warns once: "More info" -> "Run anyway"). Tell the user which case applies
  before giving them a link. Never buy a certificate or enter payment or
  identity data for the user, and never turn off Smart App Control for them.
- Free alternative that passes Smart App Control: a Microsoft Store MSIX
  (`.github/scripts/package_msix.ps1 -Store`); the Store signs it. The
  Partner Center account and submission are the user's to do.

## Both
- App icon set for every platform (`flutter_launcher_icons`), product name and
  window title set (no default `flutter_app` names).
- Build on CI (GitHub Actions: ubuntu for Android, windows for Windows),
  run `flutter analyze` and `flutter test`, then smoke-test the Windows
  installer on the runner: silent install, shortcut exists and points to the
  exe, app starts and stays alive.
- Publish as the latest GitHub release so these links always work:
  `.../releases/latest/download/<App>.apk` and `.../releases/latest/download/<App>-Setup.exe`.
- Write commit messages, PR text and release tooling comments in English.

Reference implementation: `.github/workflows/release.yml`,
`.github/scripts/`, `windows/installer/finante.iss`,
`android/app/build.gradle.kts` in the finante_app repository.
