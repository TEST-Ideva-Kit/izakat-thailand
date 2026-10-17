# T035 automated suites and offline lifecycle journeys

**Recorded:** 2026-10-11, final run after the UI agent's last review fixes.

**Status:** T035 is **not done**. Every automated suite passed on an Android API 36 emulator (debug and profile), an Android API 24 emulator (debug and profile) and an iOS 18.6 simulator (debug). There is no physical-device run and no iOS 15 minimum-OS run. See [Missing for T035 done](#missing-for-t035-done).

Every device result below is from an **emulator or simulator, not physical-device evidence**.

## What T035 asks for

From tasks.md:
- **Checks to run:** quickstart format, analyze, unit, widget and generated-code checks.
- **Where:** all integration tests on both platforms, at the minimum and current supported OS.
- **What to record:** build IDs and versions, command outputs, and all five independent story results.
- **Done also requires:** an airplane-mode force-stop/reopen, no hidden dependencies and scope wording checks. Failures remain open.

## Builds and versions

| Item | Value |
|---|---|
| Flutter | 3.47.7, stable channel, framework `abaf9c5237` (2026-10-08), engine `d8a2d6c768c3` |
| Dart / DevTools | 3.13.5 / 2.60.0, host macOS arm64 |
| Xcode | 27.0 (27A266a) |
| Gradle JDK | JDK 24 (`JAVA_HOME` for the commands only) |
| Source tree | Repository HEAD `9759e6e`, **dirty**. `apps/mobile` is entirely untracked (never committed), so no commit identifies this build; the hashes below identify the artifacts. |
| App version | `1.0.0+1`, package/bundle `com.izakat.mobile` |
| Release APK | `build/app/outputs/flutter-apk/app-release.apk`: 65,367,192 bytes, SHA-256 `b202c5bd613e17046f0ad53404017dafbb9016bd8c2737c3e49946c8478ac6d7`.<br>minSdk 24, target/compile SDK 36; ABIs arm64-v8a, armeabi-v7a, x86_64.<br>Bundles `libsqlite3mc.so`. Signed with the template debug key; release signing is undecided. |
| Release AAB | `build/app/outputs/bundle/release/app-release.aab`: 62,976,290 bytes, SHA-256 `38adff9f331911cdd35b7bd45c86eb53b6b3f92bd2f1e4062e12b2a9a686393d` |
| iOS release | `flutter build ios --release --no-codesign`: `build/ios/iphoneos/Runner.app`, 21,296 KB, minimum OS 15.0, version 1.0.0 (1).<br>SHA-256 over the sorted per-file SHA-256 list: `8ee73409ebe37b7551aca2707d888c239e7f24392c093db32ad7e89eaaa467f3`.<br>Unsigned, so no IPA. |

**Release APK manifest** (from `aapt2 dump`):
- The only permission is `com.izakat.mobile.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. There is **no `INTERNET`**.
- `allowBackup=false`; `fullBackupContent` and `dataExtractionRules` are both set.

**Build note:** a first APK attempt failed with `package dev.flutter.plugins.integration_test does not exist`. A concurrent `flutter test` from another agent had regenerated `GeneratedPluginRegistrant.java` with the dev-only plugin. Rebuilt alone, it succeeded. Release builds must not run alongside integration tests in the same checkout.

## Host checks (quickstart sequence)

All run from `apps/mobile`.

| Step | Command | Result |
|---|---|---|
| Dependencies | `flutter pub get` | exit 0 |
| l10n freshness | `flutter gen-l10n`, then byte comparison | 0 of 3 generated l10n files changed |
| Drift freshness | `dart run build_runner build` (no deletion flag), then byte comparison | `ledger_database.g.dart` unchanged (0 of 4 generated files changed overall) |
| Format | `dart format --output=none --set-exit-if-changed` over the hand-written Dart files in lib, test, integration_test and tool, generated files excluded (129 files; 130 after the chmod helper) | 0 changed, exit 0 |
| Analyze | `flutter analyze` | No issues found |
| Unit and widget | `flutter test` (39 files) | **704 passed, 0 failed**, rerun after the chmod harness change with the same result |

**Scope wording and hidden dependencies.** These are host tests in `test/release_scope_test.dart`, part of the 704:
- No obligation, eligibility or login wording (English or Thai) in any ARB value or key, or in any route.
- `dart pub deps --no-dev` closure: no network, analytics, crash-reporting, auth or backend package, and the direct dependencies equal the authorized set. The closure was 58 packages besides the app itself, none of them network clients. `web` (browser API bindings, used only by the web plugin implementations) comes in transitively; `jni` is the Java bridge used by `path_provider_android`.
- The main Android manifest has no `INTERNET` or `ACCESS_NETWORK_STATE`; only the debug and profile tooling manifests add `INTERNET`.
- No socket, HTTP, network-image or analytics code in `lib/`.
- `test/presentation/app_test.dart` separately checks shell code for logging and analytics.

**Earlier flake.** A preliminary run failed `crash_recovery_test.dart` "journal files left by a kill are rolled back, not trusted" once under full-suite load: no hot `-journal` file was found after the SIGKILL. It passed in 3 of 3 isolated runs and in this final full run. The cause is not identified, so it stays a watch item.

## New T035 evidence

- **`integration_test/ledger_lifecycle_test.dart`:** one offline journey across all five stories on real encrypted storage, using platform secure storage for the key.
  - **Data path:** entered through the service (the boundary the UI uses). Totals are checked on the overview screen and through the read API.
  - **Re-checks:** each phase first re-checks everything committed before it.
  - **Phases:**

    | Phase | Story | Steps | Expected result |
    |---|---|---|---|
    | 1 | 1 | Accounts; fund opening derived from 240,000 × 50%; full, specified and excluded selections | 169,000 THB |
    | 2 | 2 | 300,000 bonus, re-sent as an identical retry; 200 lunch with a linked 200 refund; encrypted draft with unconfirmed pasted date `03/04/2026` | 469,000 THB, one income entry |
    | 3 | 3 | Previewed DCA of 5,000 with a 50 fee | Cash 334,950; specified selection goes stale; 468,950 THB |
    | 4 | 4 | Valuation of 128,000 including the DCA; reconfirmed selection; full sale at the covered pre-sale balance, gross 130,000, fee 100 | Valuation +3,000; sale +2,000; 473,850 THB; income 300,000, expenses 350, refunds 200 |
    | 5 | 5 | Correction 1,000 → 900, backdated one day and previewed; then a void; archive; device time zone changed | History confirmed, confirmed, voided; archived balance still counted; captured dates unchanged |

  - **Default mode:** a cold reopen after every phase, in one process (background, privacy cover closes the dataset, new app over the same files and keys).
  - **Per-phase mode** (`IZK_LIFECYCLE_PHASE=1..6`): one phase per process, with **`adb shell am force-stop`** between phases. Phase 6 is the final check and clean-up.
- **`tool/device/android_t035_suites.sh [serial] [all|lifecycle]`:** airplane mode, then every suite in debug and in profile, then the per-phase lifecycle in both modes. Results go to `~/izakat-device-evidence/<time>-android-t035/` (outside the repository).
  - `flutter test` runs with `--no-uninstall`. `flutter drive` runs with `--keep-app-running`, because by default it uninstalls the app at exit, which deleted the dataset between profile phases (first attempt: `lifecycle:profile:phase2` FAIL, empty dataset; fixed and rerun).
- **iOS harness fix:**
  - **Cause:** the storage suites changed file permissions through `Process.run('chmod')`, which iOS forbids ("Starting new processes is not supported on iOS"). This failed 1 test in `encrypted_storage_test` and 28 in `dataset_deletion_test` on the simulator.
  - **Fix:** the new `test/support/posix_mode.dart` calls libc `chmod` through `dart:ffi`; no package was added. It is used in `encrypted_storage_test.dart`, `dataset_deletion_test.dart`, `deletion_scenarios.dart` and `lifecycle_scenarios.dart`.
  - **Re-verified:** host `test/platform` (95 passed) and `test/data/recovery_test.dart`; both suites rerun on the API 36 emulator in debug and profile, the iOS simulator and the API 24 emulator.

## Android API 36 emulator (current OS)

**Not physical-device evidence.**

- **Device:** Pixel_Fold AVD, `sdk_gphone64_arm64`, Android 16 (API 36), build `BE2A.250530.026.D1`, patch 2025-07-05, arm64-v8a, `ro.kernel.qemu=1`.
- **Airplane mode:** on for the whole run (`airplane_mode_on=1`).
- **Evidence folders:** `~/izakat-device-evidence/20261011T032122Z-android-t035` (suites) and `…20261011T041059Z-android-t035` (lifecycle phases rerun).

| Suite | Debug | Profile |
|---|---|---|
| ledger_lifecycle_test (one process) | PASS (1 test) | PASS |
| story_1_setup_test | PASS (2) | PASS |
| story_2_entries_test | PASS (1) | PASS |
| story_3_transfers_test | PASS (1) | PASS |
| story_4_observations_test | PASS (1) | PASS |
| story_5_corrections_test | PASS (1) | PASS |
| encrypted_storage_test | PASS (10) | PASS |
| privacy_storage_test | PASS (3) | PASS |
| dataset_deletion_test | PASS (29) | PASS |
| ledger_fault_injection_test | PASS (17) | PASS |
| ledger_performance_test | PASS (1) | PASS |
| Lifecycle phases 1–6, `am force-stop` between each | PASS ×6 | PASS ×6 (rerun with `--keep-app-running`) |

**Rerun after the chmod harness change:** `encrypted_storage_test` and `dataset_deletion_test` passed in debug and profile.

**Performance (debug, emulator, indicative only):** 10,000-operation fixture loaded in 13.9 s. First overview after a cold open: p50 629 ms, p95 1,950 ms. Opener and schema: p50 253 ms. T038 owns the baseline-device measurement.

## Android API 24 emulator (minimum OS)

**Not physical-device evidence.**

- **Device:** AVD `Izakat_API24`, Android 7.0 (API 24), google_apis arm64-v8a, pixel_5 profile, `-gpu swiftshader_indirect`.
- **Airplane mode:** on, set through `settings put global airplane_mode_on 1` plus the broadcast (`cmd connectivity airplane-mode` does not exist on API 24). The active default network was "none".
- **Logs:** `/tmp/izk_t035/final/api24/` (host scratch folder, outside the repository).

| Suite | Debug (profile below) |
|---|---|
| encrypted_storage_test (cipher guard, wrong/absent key, plaintext refusal, I/O failure) | PASS (10) |
| privacy_storage_test | PASS (3) |
| dataset_deletion_test | PASS (29) |
| story_1 … story_5 | PASS ×5 |
| ledger_lifecycle_test (one process) | PASS |
| ledger_fault_injection_test | PASS (17) |
| Lifecycle phases 1–6, `am force-stop` between each | PASS ×6 |

**API 24 specifics observed:**
- `libsqlite3mc.so` loads, and the cipher guard passes on API 24 bionic.
- `flutter_secure_storage` (Android Keystore) stores and retrieves the dataset key across force-stops.
- Android 12+ `dataExtractionRules` do not apply; the legacy `fullBackupContent` rules and `allowBackup=false` govern. The backup behaviour itself was not exercised here; it remains in T036 with physical devices.

### Android API 24 emulator (profile)

`flutter drive --profile`, with `--keep-app-running` for the per-phase lifecycle runs.

| Suite | Profile |
|---|---|
| encrypted_storage_test, privacy_storage_test, dataset_deletion_test | PASS ×3 |
| story_1 … story_5 | PASS ×5 |
| ledger_lifecycle_test (one process), ledger_fault_injection_test | PASS ×2 |
| Lifecycle phases 1–6, `am force-stop` between each | PASS ×6 |

**Totals for API 24:** 32 PASS, 0 FAIL across debug and profile. Afterwards the app was uninstalled and the AVD shut down.

## iOS 18.6 simulator

**Not physical-device evidence.**

- **Device:** iPhone 16, `AF2AEC0A-77E5-4448-B444-4D794369E03C`, runtime iOS 18.6 (22G86).
- **Mode:** debug only. Flutter does not support profile or release mode on simulators, so there is no iOS profile run.
- **Network:** the simulator shares the host network and has no airplane mode. "Offline" here means only that the app makes no network call, which the host-side checks cover. It is not a device airplane-mode run.
- **Logs:** `/tmp/izk_t035/final/ios/`.

| Suite | Debug | Notes |
|---|---|---|
| encrypted_storage_test (Keychain key store, cipher guard, wrong/absent key, I/O failure) | PASS (10) | First run FAIL (1): `Process.run('chmod')` is forbidden on iOS. Passed after the FFI fix. |
| privacy_storage_test (`isExcludedFromBackup` channel readback, PrivacyCover, file scan) | PASS (3) | |
| dataset_deletion_test | PASS (29) | First run FAIL (28), same cause. Passed after the fix. |
| story_1 … story_5 | PASS ×5 | |
| ledger_lifecycle_test (one process, cold reopen per phase) | PASS | |
| ledger_fault_injection_test | PASS (17) | |

No presentation failures and no iOS-only product failures. The only iOS-only failure was the test harness itself, now fixed. The app was uninstalled from the simulator afterwards; the simulator was left booted.

## Five independent story results

| Story | Test | API 36 debug / profile | API 24 debug / profile | iOS sim debug |
|---|---|---|---|---|
| 1 Setup | `story_1_setup_test`: 40,000 + 120,000 + 9,000 with undecided investments incomplete; ownership 50% of 100,000 then a 5,000 owned withdrawal is 45,000; portfolio 100,000 vs 60,000 + 40,000; a 110,000 total blocks the switch until explained; cold relaunch | PASS / PASS | PASS / PASS | PASS |
| 2 Entries | `story_2_entries_test`: bonus 300,000 then expense 200 give 469,000 then 468,800; a 200 refund of 1,000 nets 800; filters, templates, a retried command and two identical purchases; cold relaunch | PASS / PASS | PASS / PASS | PASS |
| 3 Transfers | `story_3_transfers_test`: DCA 5,000 gives 335,000 / 125,000 and 469,000; with a 50 fee 334,950 and 468,950; cross-currency and untracked fixtures; correction and void stay atomic; cold relaunch | PASS / PASS | PASS / PASS | PASS |
| 4 Observations | `story_4_observations_test`: 128,000 on 125,000 derives +3,000; full and partial sales; an uncertain same-day observation stays unresolved; a stale specified amount stays outside the subtotal; cold relaunch | PASS / PASS | PASS / PASS | PASS |
| 5 Corrections | `story_5_corrections_test`: backdate and void, correct a covered transfer, revise selection and ownership, inspect originals, change time zone, archive; offline relaunch | PASS / PASS | PASS / PASS | PASS |

The story tests seed balances through the service and drive the story's screens. They are the "independent story results" T035 asks for. The UI agent wrote them; this run executed them.

## Missing for T035 done

1. **Physical devices.** No run on the reference Pixel 6a / Android 14 or iPhone 11 / iOS 17, or on any physical device. Emulators and simulators are not a substitute for ACC-09/ACC-10.
2. **iOS minimum OS (15).** The iOS 15.5 simulator runtime is unsupported on this macOS host. No iOS 15 run exists, on any device.
3. **iOS profile/release and the installed iOS artifact.** Simulators run debug only. There is no device run of the profile or release build, and no signed IPA (release signing is undecided).
4. **iOS airplane mode and force-stop.** The simulator has no airplane mode and shares the host network. The iOS cold reopen is in-process; there is no OS-level kill of the app between phases. On a device, use `tool/device/ios_kill_mid_commit.sh` and its relatives.
5. **Installed release artifacts.** The quickstart's "exercise the same journeys on installed artifacts" was not done: integration tests run debug and profile builds. The release APK, AAB and iOS app were built and inspected but not exercised by a journey.
6. **The quickstart's manual journeys.** Native backup/transfer/restore, uninstall/reinstall and the plaintext-client file inspection were not run here. They belong to T036 and the device runbook.
7. **Coverage gaps in this run.**
    - `ledger_performance_test` was not run on API 24 or on the iOS simulator. T038 owns performance on the baseline devices.
    - The quickstart's "10 cold launches / 30 warm repetitions" protocol is T038 / acceptance work, not run here.
