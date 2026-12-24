# JaiZakat mobile (prototype shell)

Flutter shell for the synthetic-data personal money ledger (`specs/002-core-ledger`).
Scope: this app only; legacy `apps/frontend` and `apps/backend` are not used.

[Internal Android pilot plan](../../docs/releases/internal-pilot/plan.md): small invited cohort, candidate checks and weekly feedback before broader release.
Use the [pilot build guide](../../docs/releases/internal-pilot/build-guide.md) and [tester tasks](../../docs/releases/internal-pilot/tester-guide.md) for the sample-data trial.

## Upcoming Android-first milestone

[Feature 006](../../specs/006-android-slip-automation/spec.md) records approved requirements for optional Supabase anonymous/email-code identity, default device lock, consented image discovery and validated auto-import, and monthly native-store Pro automation. These integrations are not implemented by the requirements update; the package/runtime notes below describe the current prototype. Financial storage and OCR remain on-device.

## Pinned toolchain

- Flutter `3.47.7` (stable) / Dart `3.13.5`, installed workspace-locally in `../../.tooling/flutter` (not on PATH).
- Direct packages are pinned exactly in `pubspec.yaml`; resolved transitive versions are in `pubspec.lock`.
- No auth, networking, analytics, biometrics, Supabase or SQLCipher packages. OCR: only the on-device `flutter_onnxruntime` spike with bundled PaddleOCR models (`specs/005-capture-recovery/validation/ocr-spike.md`).
- Platform minimums: Android API 24, iOS 16.0 (raised from 15.0 by product-owner decision 2026-10-22: ONNX Runtime needs iOS 16).

## Commands

```sh
export PATH="$PWD/../../.tooling/flutter/bin:$PATH"
flutter pub get
flutter analyze
flutter build ios --release --no-codesign
flutter build apk --release   # needs Android SDK 36 + accepted licenses
flutter build appbundle --release   # AAB for Google Play testing
```

Release builds require ignored `android/key.properties` referencing an external keystore; they never fall back to debug signing. Pilot builds remain sample-data-only and need physical-device acceptance before distribution. See the pilot build guide above.
