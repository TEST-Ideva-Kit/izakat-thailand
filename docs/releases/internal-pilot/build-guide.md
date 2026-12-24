# Building the internal pilot

Use the existing Flutter/Android tools and existing synthetic-data notice; no new package or telemetry is needed. See [tester instructions](tester-guide.md) and [pilot gates](plan.md). Do not distribute a candidate just because compilation passes.

## Signing

`android/app/build.gradle.kts` loads ignored `android/key.properties` and requires a release key at `preReleaseBuild`. Debug/profile builds do not require it. Release builds no longer use the public debug key.

The first local pilot key is outside the application repository at workspace `.local-signing/internal-pilot/pilot.p12`. Its private configuration is kept alongside it and copied into ignored `apps/mobile/android/key.properties`; directory mode is 0700 and private files are 0600. This key is for internal pilots, not a production signing decision. No credentials belong in Git, logs or tester bundles.

Before distributing, the signing owner must retain an access-controlled, durable copy of the key and its private configuration outside this machine. Losing the key prevents compatible updates. A second copy on the same disk is not disaster recovery. Do not regenerate/overwrite this key for each build.

For a different authorized build machine, restore the key securely and create `apps/mobile/android/key.properties` with `storeFile` (absolute path), `storePassword`, `keyAlias` and `keyPassword`. The four names follow [Flutter's signing guidance](https://docs.flutter.dev/deployment/android#configure-signing-in-gradle). Never commit their values.

## Validate and build

From `apps/mobile`:

```sh
export PATH="$PWD/../../.tooling/flutter/bin:$PATH"
# On this workstation; use an installed JDK 17+ elsewhere.
export JAVA_HOME='/Applications/Android Studio.app/Contents/jbr/Contents/Home'
find lib test integration_test tool -name '*.dart' ! -name '*.g.dart' ! -name 'app_localizations*.dart' -print0 \
  | xargs -0 dart format --output=none --set-exit-if-changed
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
bash test/tool/android_release_checks_test.sh
bash test/tool/device_lib_guard_test.sh
flutter build apk --release
flutter build appbundle --release   # Google Play internal/closed testing upload
```

Install the locked dependencies with `flutter pub get` first on a fresh checkout. Run these commands sequentially without source edits: Flutter test/build commands share generated platform files. Keep the release build's pub step enabled: this SDK regenerates the native plugin registrant without dev-only integration plugins there. Keep `pubspec.yaml` and `appBuildVersion` in `lib/app/dependencies.dart` equal: backup manifests require the numeric `major.minor.patch+build` format. Put pilot labels in artifact filenames and release records. Do not override only the APK version at build time. Increase the build number for subsequent candidates.

Verify the artifact with the installed Android build-tools `apksigner verify --verbose --print-certs`, compare its signer fingerprint with the retained pilot certificate, and compute `shasum -a 256` on the exact APK being shared. For Google Play testing, upload `build/app/outputs/bundle/release/app-release.aab` (package `com.jaizakat.app`), record its SHA-256 the same way, and check it with `jarsigner -verify -verbose -certs`. Use `aapt2 dump badging` and `dump permissions` to check package/version/minSdk and the current offline permission boundary. Capture the exact tool versions and source changes with the candidate.

## Device checks and distribution

Use an isolated, disposable synthetic-data installation. Existing integration suites can delete their test dataset/keys and must never target a valued installation.

Run existing `tool/device/android_release_checks.sh <serial> --skip-build` on the exact candidate, with `IZK_EVIDENCE_ROOT` set outside the application repository. Exit 1 means failed/inconclusive checks; exit 2 means MANUAL checks remain pending. Inspect `results.tsv`, device identity and the manual evidence. Unavailable socket inspection is inconclusive and blocks that gate; use an independent device-level network inspection before marking it passed. Do not weaken the check to manufacture a pass.

Complete [tester tasks](tester-guide.md) on a physical Android phone, including separate-installation restore, update preservation and interrupted writes/recovery per the existing [device runbook](../../../specs/002-core-ledger/validation/device-runbook.md). Record manual observations with date, candidate hash and device model/OS. Existing emulator evidence is not physical-device acceptance.

Choose private APK delivery only after a named coordinator/support contact and restricted feedback location are recorded. Share only the APK, its checksum/version and tester guide; never share the signing directory or raw evidence/source snapshot. No invitations or uploads are automatic. Pilot entries remain synthetic until the personal-data gate passes.
