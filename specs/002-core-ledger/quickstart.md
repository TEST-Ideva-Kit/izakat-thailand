# Future implementation and validation quickstart

**Status:** Executed on the host, Android emulators and an iOS simulator (2026-10-11); physical-device journeys not yet run. The first sections below are the original plan. [Actual environment and commands](#actual-environment-and-commands-2026-10-11) records what ran and how to rerun it. Results are in [validation/automated.md](validation/automated.md) and the index in [validation/README.md](validation/README.md).

## Prerequisites

Use [plan.md](plan.md) as the ordered gate sequence. Resolve the dependency-change rule before installation; pin and record the SDK, package lockfile, platform minimums, native build tools and devices. Use synthetic data only. Keep the legacy apps and unrelated working-tree changes intact.

From the application repository root, initial environment checks:

```sh
flutter --version
dart --version
flutter doctor -v
flutter devices
```

The future scaffold location is `apps/mobile`; create only if it does not already exist. Set the application identifier as a deliberate distribution decision before a store build. Do not run the repository's legacy npm scripts to validate Flutter.

After scaffold, dependency resolution and source implementation, run inside `apps/mobile`:

```sh
flutter pub get
flutter gen-l10n
dart run build_runner build
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
```

Do not use generated-code deletion flags to hide conflicting hand-written files. Review generated files and schema changes.

## Device evidence

For each recorded Android/iOS target, substitute its ID in these future commands:

```sh
flutter test integration_test/ledger_lifecycle_test.dart -d DEVICE_ID
flutter test integration_test/encrypted_storage_test.dart -d DEVICE_ID
flutter run --profile -d DEVICE_ID
```

Then create release builds and exercise the same journeys on installed artifacts. Capture OS/version, hardware, build mode, SDK/package versions and outcome. Integration-test success does not substitute for native backup, OS-transfer, uninstall/reinstall or force-kill procedures.

Required journeys:

1. In airplane mode create accounts and opening evidence, add a 300,000 THB bonus to a 169,000 THB example dataset and obtain 469,000 THB. No Nisab/Hawl conclusion appears.
2. Move money into a DCA investment with an explicit fee. Check conservation, income/expense classification and exact retry after interruption.
3. Post a cross-currency transfer with two authoritative amounts and dated FX; missing conversion leaves an incomplete subtotal.
4. Confirm an absolute investment valuation with coverage, then correct an earlier transfer. The target is retained, the derived adjustment changes or review is required; no double-counting.
5. Change a specified included amount, post a balance change and a compensating change. Its old confirmation remains stale until reviewed.
6. Switch portfolio/holdings representation with dated reconciliation; mismatch blocks a misleading total. Resolve an untracked account without adding money twice.
7. Reject a known negative-balance result; keep ambiguous chronology in review. Future entries remain drafts. Exercise Thai Buddhist-era and Gregorian input consistently.
8. Archive an account and retain its balance/history. Preview and commit a correction; earlier revisions stay inspectable.
9. Background/lock/force-stop/relaunch. Confirm protected snapshots and recovery of committed data and encrypted drafts.
10. Interrupt confirmed dataset deletion, relaunch and resume it. Confirm database, sidecars, temporary files and key are gone before success is shown.

For encryption, seed a recognizable synthetic marker; inspect files with a plaintext client and try a wrong key. Assert cipher support in the release binary. Test all configured backup/transfer paths and an orphaned key/database independently. Search sanitized logs and captured outbound traffic for the marker; no financial payload or key may appear.

Follow the fixed devices, 10 cold launches, 30 warm repetitions, five replays and participant protocol in [acceptance.md](checklists/acceptance.md). Use actual observations for the spec's usability targets and document failures without relabeling them as passes.

## Completion evidence

Record results in a future `validation/` directory, mapped to FR-001–021 and the spec's success criteria. Mark unrun tests explicitly. The ledger prototype is accepted only when all mandatory feature checks pass; it is not the first production release of the full PRD.

## Actual environment and commands (2026-10-11)

**Toolchain:**
- Flutter 3.47.7 / Dart 3.13.5 is vendored (git-ignored) at `izakat-thailand/.tooling/flutter`.
- Gradle needs JDK 17 or later; JDK 24 was used, set through `JAVA_HOME` for the command only.
- Xcode 27.0 for iOS builds.

```sh
cd izakat-thailand/apps/mobile
export PATH="$PWD/../../.tooling/flutter/bin:$PATH"
export JAVA_HOME=/Library/Java/JavaVirtualMachines/jdk-24.jdk/Contents/Home   # any JDK 17+
flutter pub get
flutter gen-l10n
dart run build_runner build            # no deletion flag; generated files must not change
find lib test integration_test tool -name '*.dart' ! -name '*.g.dart' ! -name 'app_localizations*.dart' -print0 \
  | xargs -0 dart format --output=none --set-exit-if-changed
flutter analyze
flutter test                           # unit, widget, service, scope and dependency checks
```

**Devices used (none physical):**

| Target | How to start it | Notes |
|---|---|---|
| Android API 36 emulator (current OS) | `~/Library/Android/sdk/emulator/emulator -avd Pixel_Fold -no-window -no-audio -no-boot-anim` | |
| Android API 24 emulator (minimum OS) | `~/Library/Android/sdk/emulator/emulator -avd Izakat_API24 -no-snapshot -no-audio -no-window -gpu swiftshader_indirect` | Airplane mode through `adb root`, `settings put global airplane_mode_on 1` and the `AIRPLANE_MODE` broadcast; `cmd connectivity airplane-mode` does not exist on API 24 |
| iOS 18.6 simulator (iPhone 16) | Opened through Xcode's DeviceHub, or `xcrun simctl boot <udid>` | Debug only (simulators cannot run profile or release). No airplane mode. The iOS 15.5 runtime is unsupported on this macOS host |

**Integration tests:**

```sh
flutter test integration_test/<suite>.dart -d <device>                                   # debug
flutter drive --profile --driver=test_driver/integration_test.dart \
  --target=integration_test/<suite>.dart -d <device>                                     # profile (Android)
tool/device/android_t035_suites.sh <serial> [all|lifecycle]                              # all suites, debug + profile,
                                                                                         # airplane mode, force-stop phases
```

- **Suites:** `ledger_lifecycle_test` (journey 9 and the five stories), `story_1`…`story_5`, `encrypted_storage_test`, `privacy_storage_test`, `dataset_deletion_test`, `ledger_fault_injection_test`, `ledger_performance_test`.
- **Per-phase lifecycle runs:** `--dart-define=IZK_LIFECYCLE_PHASE=1..6` with `--no-uninstall` (`flutter test`) or `--keep-app-running` (`flutter drive`), and `adb shell am force-stop com.izakat.mobile` between phases.
- **Physical-device scripts:** `tool/device/*.sh`, following [validation/device-runbook.md](validation/device-runbook.md).
- **Evidence:** written to `${IZK_EVIDENCE_ROOT:-$HOME/izakat-device-evidence}`, outside the repository.

**Release artifacts:**

```sh
flutter build apk --release && flutter build appbundle --release && flutter build ios --release --no-codesign
```

All are debug-signed or unsigned; no distributable build exists. Do not build while an integration test runs in the same checkout: the test regenerates the plugin registrant with dev-only plugins.

