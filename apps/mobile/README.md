# Izakat mobile (prototype shell)

Flutter shell for the synthetic-data personal money ledger (`specs/002-core-ledger`).
Scope: this app only; legacy `apps/frontend` and `apps/backend` are not used.

## Pinned toolchain

- Flutter `3.47.7` (stable) / Dart `3.13.5`, installed workspace-locally in `../../.tooling/flutter` (not on PATH).
- Direct packages are pinned exactly in `pubspec.yaml`; resolved transitive versions are in `pubspec.lock`.
- No auth, networking, analytics, OCR, biometrics, Supabase or SQLCipher packages.
- Platform minimums: Android API 24, iOS 15.0.

## Commands

```sh
export PATH="$PWD/../../.tooling/flutter/bin:$PATH"
flutter pub get
flutter analyze
flutter build ios --release --no-codesign
flutter build apk --release   # needs Android SDK 36 + accepted licenses
```

Release signing is not configured; see `specs/002-core-ledger/validation/toolchain.md`.
