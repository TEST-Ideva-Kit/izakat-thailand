# Physical-device runbook: T003, T004, T005, T036 and the device parts of ACC-09/10/11/14 (plus T038)

**Prepared:** 2026-10-11. **Status:** procedure only; nothing in this file has been run on a physical device. Helper scripts are in `apps/mobile/tool/device/`.
- The scripts were syntax-checked (`bash -n`). `shellcheck` is not installed on the preparing machine, so they are **not** shellcheck-verified.
- Only `android_release_checks.sh` was partly exercised: on the shared emulator, through its build and APK checks, which found and fixed three parsing bugs. Further emulator smoke runs were stopped so as not to disturb another agent's emulator session.
- The two Dart probes in `tool/device/probes/` pass `flutter analyze` but have not run on any device.

Synthetic data only. Never install these builds on a phone that holds real financial data. Do not sign in to real banking or financial accounts on the test devices.

## 0. What this closes, and what it cannot

| Gate | Device evidence this runbook produces | Still not closed by it |
| --- | --- | --- |
| T003 | Right/wrong/absent/locked keys, orphan states, interrupted init, corruption and I/O failure on physical Android and iOS release-equivalent builds; release-mode cipher guard | — |
| T004 | Physical release builds: DB/WAL/temp/log scans, plaintext-client check, network, cloud backup, device-to-device transfer and restore, iOS backup exclusion, background cover; minimum and current OS | — |
| T005 | Deletion/reset suites and interruption at every boundary on physical devices; "every Phase 1 exit criterion" once T003 and T004 pass | — |
| T036 | The same inspection repeated on the **final** release packages | Must be re-run after the last product change (T035) |
| ACC-09/10/11 | Device parts above, plus force-stop/relaunch offline and real process kill mid-commit | ACC-10 accessibility parts are T037 |
| ACC-14 / T038 | Baseline-device cold launches and probe timings | Needs the baseline devices or a substitute declared **before** measuring |

Tick a task in `tasks.md` only after its whole procedure passes and the evidence has been written into the matching validation file:
- `validation/storage-spike.md` for T003–T005;
- `validation/privacy.md` for T036;
- `validation/performance.md` for T038.

A FAIL keeps the task open. Fix it, then re-run every affected check.

## 1. Devices, tools and setup

**Device matrix** (from `checklists/acceptance.md`; record exact model, OS build and patch level):

| Role | Device | Notes |
| --- | --- | --- |
| Android baseline | Pixel 6a, Android 14 | Physical. Factory-reset test device. Google test account for backup only. |
| Android minimum | API 24 (Android 7.0) | Physical if available. Otherwise an x86_64/arm64 API 24 emulator image (allowed for min-OS per acceptance; label it). |
| iOS baseline | iPhone 11, iOS 17 | Physical. Passcode set. Test Apple ID for iCloud backup only. |
| iOS minimum | iOS 16 (was iOS 15 until the 2026-10-22 decision, [toolchain.md](toolchain.md)) | Physical if available. Otherwise an iOS 16 simulator (allowed for min-OS; backup/Keychain-lock checks need hardware). |

If a baseline device cannot be obtained, write the substitute (equal or slower hardware, same OS major) into `validation/performance.md` **before** any measurement. Never switch device after a result.

**Host tools** (macOS). Each script fails with a clear message if a tool is missing.
- Flutter: the vendored `.tooling/flutter/bin` is picked up automatically.
- JDK 17 or later. The scripts switch away from an older `JAVA_HOME`; Gradle 9.3 needs it.
- Android SDK platform-tools (`adb`) and build-tools (`aapt2`): from `ANDROID_SDK_ROOT` or `~/Library/Android/sdk`.
- Xcode 15 or later (`xcrun devicectl`, `xcrun xctrace`) and stock `sqlite3` (`/usr/bin/sqlite3`, no cipher support — that is the point).
- Optional: libimobiledevice (`idevicesyslog`). Without it, `ios_log_scan.sh` uses `sudo log collect --device-udid`.

**Evidence** is written to `${IZK_EVIDENCE_ROOT:-$HOME/izakat-device-evidence}/<UTC timestamp>-<label>/`. The scripts refuse a folder inside the repository. Every folder contains:
- `run.log`;
- `results.tsv` (`PASS` / `FAIL` / `MANUAL` per check);
- `device.txt` (model, OS, build, ABI, patch level) with battery and thermal state;
- the raw logs and pulled files.

`MANUAL` rows need a human verdict written into the validation file. Copy only non-financial results into the repository: counts, PASS/FAIL, versions, hashes. Do not copy pulled databases or screenshots that show content.

**Record per session:** `git rev-parse HEAD`, `flutter --version`, the APK `sha256` (written by `android_release_checks.sh`), the IPA/app build number, device battery and thermal state, and airplane-mode status.

**Device preparation**
- Android: Developer options, USB debugging, "Stay awake". Screen lock (PIN) set. Airplane mode on for every run except the backup steps.
- iOS: Developer Mode on, device trusted. Passcode set, with "Require Passcode: Immediately". For development builds, set a development team and signing in Xcode for bundle ID `com.izakat.mobile`; the repository has no signing configured. Airplane mode on except for backup.

## 2. Quick start (order to run)

From `apps/mobile`, with `<serial>` from `adb devices` and `<id>` from `xcrun devicectl list devices` or `flutter devices`:

```sh
# Android (Pixel 6a, then the API 24 device)
tool/device/android_release_checks.sh <serial>          # T004 release APK + installed checks
tool/device/android_storage_suites.sh <serial>          # T003/T004/T005/T020/T021 suites, profile
tool/device/android_plaintext_client_check.sh <serial> --keep   # T004 plaintext client
tool/device/android_backup_checks.sh <serial>           # T004 backup/transfer (needs the kept dataset)
tool/device/android_kill_mid_commit.sh <serial>         # T021/ACC-08 real process death (15 cases, ~30-45 min)
tool/device/android_before_first_unlock.sh <serial>     # T003 locked state (interactive, reboots)
# iOS (iPhone 11, then iOS 16, the minimum since 2026-10-22)
tool/device/ios_log_scan.sh <udid> 600 &                # capture while the suites run
for s in encrypted_storage_test privacy_storage_test dataset_deletion_test ledger_fault_injection_test; do
  flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/$s.dart -d <id>; done
flutter test integration_test/privacy_storage_test.dart -d <id> --dart-define=T004_KEEP_DATASET=true
tool/device/ios_container_scan.sh <id>                  # T004 plaintext client (dev-signed build)
tool/device/ios_backup_inspect.sh ~/Library/Application\ Support/MobileSync/Backup/<UDID>
tool/device/ios_kill_mid_commit.sh <id>
flutter drive --driver=test_driver/integration_test.dart --target=tool/device/probes/locked_key_probe_test.dart -d <id>   # T003 locked key (interactive, debug)
# Performance (T038), baseline devices only
tool/device/perf_probe_run.sh <serial-or-id> perf-<device>
tool/device/android_cold_launch.sh <serial> 10
```

Then do the manual sections below: real cloud backup and restore, device-to-device transfer, app switcher, reinstall/orphan key, power loss.

## 3. Android procedures

### A1. Release build and installed-app checks (T004, ACC-09) — `android_release_checks.sh <serial>`

1. The script builds `flutter build apk --release` (skip with `--skip-build`) and records its sha256.
2. It inspects the APK with `aapt2`.
3. It installs the APK, launches it, and checks sockets owned by the app uid in `/proc/net/{tcp,tcp6,udp,udp6}`, `FLAG_SECURE` in `dumpsys window windows`, and foreground and recents screenshots.
4. It scans logcat.

**Pass criteria:**
- no `android.permission.INTERNET`;
- `allowBackup=false`, with both rule resources declared;
- the app is not direct-boot aware;
- `minSdkVersion` is the declared minimum (24);
- 0 sockets for the app uid;
- `FLAG_SECURE` set;
- `foreground.png` and the app tile in `recents.png` are black (MANUAL: look at them);
- 0 logcat pattern hits.

The release app is the product shell. Exercise ledger screens (create synthetic accounts and entries) **before** the socket and logcat steps, so ledger code paths run in release.

### A2. Storage suites in profile mode (T003, T004, T005, T020, T021) — `android_storage_suites.sh <serial>`

Runs `encrypted_storage_test`, `privacy_storage_test`, `dataset_deletion_test` (T005 + T020 lifecycle over real tables and drafts) and `ledger_fault_injection_test` with `flutter drive --profile`, then scans logcat.

**Pass:** every suite `All tests passed`, all four `T00x/T021 mode=profile` lines present, 0 logcat hits. `privacy_storage_test` itself scans every app-private file mid-transaction, after commit, after a large sort and after close. Record its `scanned=… hits=0, new temp entries=0` line.

Release mode itself cannot be attached by `flutter drive`. The cipher guard has no `assert` or `kReleaseMode` branch; record that A1's release launch opened the app's dataset (MANUAL: create a dataset in the release app and relaunch it).

### A3. Plaintext-client check (T004) — `android_plaintext_client_check.sh <serial> [--keep]`

A non-rooted phone does not expose a release app's private files. This check therefore uses a **debug** build in the production location; the cipher, file format and storage code are identical in every build mode.

1. The script creates a kept dataset (`privacy_storage_test` with `--dart-define=T004_KEEP_DATASET=true`).
2. It pulls `files/izakat_dataset` and `shared_prefs` with `run-as` + `tar`.
3. On the host it runs the stock `sqlite3` client against the copy.

**Pass:**
- stock `sqlite3` reports `file is not a database`;
- no `SQLite format 3` header in any file;
- 0 pattern hits;
- no 64-hex run in the secure-storage preferences (no plaintext key);
- the marker holds only format, ID, generation, alias and state.

Use `--keep` before A4.

### A4. Backup, cloud and device-to-device (T004, ACC-09)

**Scripted** — `android_backup_checks.sh <serial>` (needs A3's `--keep` dataset):
1. LocalTransport cloud backup: expect `Backup is not allowed`.
2. GMS D2D test mode: no `izakat_dataset` or `FlutterSecure*` path in the measured set.
3. LocalTransport device-transfer backup, then `pm clear`, then restore: the dataset and the secure-storage preferences are not restored; the control file is.

**Manual, real backup (Pixel 6a):**
1. Sign in with a *test* Google account.
2. Create a synthetic dataset in the **release** app (A1 build).
3. Run Settings > System > Backup > Back up now.
4. Factory-reset the phone, or use a second test phone, and restore from that backup during setup.
5. Install the same release APK if it is not restored, and open the app.

**Pass:** the dataset is absent and no previous synthetic name appears. The app shows first-run setup (`empty`), never old balances. A "restored without key" `unavailable` screen is also acceptable, but must never show zero balances. Capture a screenshot of the first screen and `adb shell run-as` listings if a debug build is used.

**Manual, real device-to-device:**
1. Prepare a second test Android phone.
2. During its setup, choose "Copy apps & data" (cable or wireless) from the Pixel holding the synthetic dataset.

**Pass:** same as the real backup.

### A5. Locked key / before first unlock (T003) — `android_before_first_unlock.sh <serial>`

The dataset key has no user-authentication requirement, so Android has no locked-key state while the app runs. The relevant state is credential-encrypted storage before the first unlock after a reboot.

1. The script reboots the device.
2. Without unlocking, it tries `am start`.
3. It asks you to unlock, then relaunches.

**Pass:**
- no app process before the first unlock (the app is not direct-boot aware);
- after unlock the existing dataset opens (not setup or empty);
- 0 logcat hits.

Also run `flutter drive --driver=test_driver/integration_test.dart --target=tool/device/probes/locked_key_probe_test.dart -d <serial>`. (`flutter test` would run a file outside `integration_test/` on the host, not on the device.) Expected on Android: `IZK-LOCKED-READ open`. Locking the screen does not lock this key; record that.

### A6. Reinstall and orphan states (T003, ACC-10)

On Android, uninstall removes both the app files and the Keystore-backed preferences.

1. Create a dataset.
2. Run `adb uninstall com.izakat.mobile`, then reinstall.

**Pass:** first-run setup. No orphan key remains: `encrypted_storage_test` "orphan database and orphan key" covers the in-app states.

### A7. Real process death mid-commit (ACC-08, T021 on device) — `android_kill_mid_commit.sh <serial> [scenario:point …]`

For each of insert/edit/void × the five fault points:
1. A profile build of `tool/device/probes/kill_mid_commit_probe_test.dart` seeds a probe dataset with platform secure storage.
2. It submits the command and parks at the point, printing `IZK-AT:<point>`.
3. The script runs `adb shell am force-stop com.izakat.mobile`. The system SIGKILLs the process, and no Dart or SQLite code runs.
4. A verify run reopens the dataset through the production bootstrap and opener.

**Pass, every case:** `IZK-VERIFY PASS`. This means:
- `integrity_check` is `ok` and `foreign_key_check` is empty;
- the ledger revision is old (r5) for kills before COMMIT and new (r6) for after-commit-before-ACK;
- no partial revision rows;
- the same-ID retry gives `Committed` (old) or `AlreadyCommitted` (new), and a second retry gives `AlreadyCommitted`;
- the probe dataset is then deleted.

Run time is about 2–3 minutes per case, because every phase is a build and install.

The arm phase starts from a clean slate, like the existing device suites: it deletes every app-owned dataset key on the device, because key aliases are device-wide and a leftover key reads as an orphan key. Run the probes only on test devices with synthetic data. A previous aborted case needs nothing extra; the next arm phase cleans up.

**Power-loss approximation:**
1. Arm one case manually: `afterReceiptBeforeCommit` (the run with `IZK_PHASE=arm` from A7).
2. When `IZK-AT:` appears, force a hardware restart by holding the power button about 30 s on a Pixel. This skips `sync`, unlike `adb reboot`.
3. After boot, unlock and run the verify phase.

**Pass:** same as A7. It is an approximation: the flash controller's own cache is not tested. True battery-pull testing needs a device with a removable battery or a power-cut rig; record it as not done if unavailable.

### A8. Offline force-stop/relaunch (ACC-10)

1. Turn airplane mode on.
2. In the release app, create synthetic accounts and entries, then force-stop it.
3. Relaunch.

**Pass:** the same balances and the same history, with no network prompt.

### A9. Minimum OS (API 24)

Repeat A1, A2 and A3 on the API 24 device, plus A4's scripted part if GMS is present.

API 24 is in the range where Auto Backup uses `backup_rules.xml`. `allowBackup=false` must still give `Backup is not allowed`; record the `bmgr` output. An emulator image is acceptable here; label it.

## 4. iOS procedures

### B1. Builds and installation

- **Development-signed build** (needed for the container copy, `flutter drive` and the probes): set a team in Xcode for `com.izakat.mobile`. `flutter drive` / `flutter test -d <id>` then build and install automatically.
- **Release build:**
  1. Run `flutter build ipa --release --export-method development`, or archive in Xcode.
  2. Install with `xcrun devicectl device install app --device <id> build/ios/ipa/*.ipa` (or the `.app`).
  3. Record the build number and IPA sha256.
- Release-signed or TestFlight builds cannot be container-copied; inspect them through backups (B4).

### B2. Suites in profile mode (T003, T004, T005, T020, T021)

1. Start `tool/device/ios_log_scan.sh <udid> 900` in a second terminal.
2. Run the four `flutter drive --profile` suites (Quick start).

**Pass:** all suites pass; the log capture contains the `mode=profile` lines and 0 pattern hits. Note: `debugPrint` output also goes to the `flutter drive` console; keep those logs too.

### B3. Plaintext-client check (T004) — `ios_container_scan.sh <id>`

1. Run `privacy_storage_test` once in debug with `--dart-define=T004_KEEP_DATASET=true`.
2. Run `ios_container_scan.sh`, which copies `Library/Application Support` with `xcrun devicectl device copy from --domain-type appDataContainer --domain-identifier com.izakat.mobile` and runs the same checks as A3.

**Pass:** same as A3.

Also copy `Library/SplashBoard` the same way (change `--source`). Inspect the snapshot images: they must show the cover, not content. That gives app-switcher evidence (B6).

### B4. Backup exclusion, iCloud backup, restore and Quick Start transfer (T004, ACC-09)

**Local backup (proves `isExcludedFromBackup` on the dataset directory)**
1. With a synthetic dataset created in the release or development app, connect the device to the Mac.
2. In Finder > device, turn **off** "Encrypt local backup" and click "Back up Now".
3. Run `tool/device/ios_backup_inspect.sh "$HOME/Library/Application Support/MobileSync/Backup/<UDID>"`. Terminal needs Full Disk Access.

**Pass:**
- `app_domain_files.tsv` has no path under `Library/Application Support/izakat_dataset`;
- the app domain is present (so the backup did include the app);
- 0 pattern hits in the app's backed-up files.

This is the "Finder backup inspection" required for T004. Apple documents `isExcludedFromBackup` as guidance only, which is why it is checked rather than assumed. The app's own guard is indirect evidence of the attribute read-back: `createDataset` fails with `ioFailure` when the native channel does not confirm the attribute (AppDelegate `com.izakat.mobile/backup_exclusion`). Dataset creation succeeding in B2 on the device shows the channel returned `true`.

**Encrypted local backup and restore**
1. Make an **encrypted** Finder backup; it includes the Keychain.
2. Erase the device and restore that backup.
3. Open the app.

**Pass:** no previous dataset, and never old balances. The `WhenUnlockedThisDeviceOnly` key does not migrate, and the dataset was excluded, so the app shows first-run setup.

**iCloud backup and restore**
1. Sign in with a test Apple ID and run Settings > iCloud > iCloud Backup > Back Up Now.
2. Erase the device, or use a second test iPhone, and restore from that iCloud backup.

**Pass:** as above. Also record Settings > Apple ID > iCloud > Manage Storage > Backups > device > app size (small; the dataset is excluded).

**Quick Start device-to-device transfer**
- Set up a second test iPhone with Quick Start from the device holding the dataset.

**Pass:** as above.

### B5. Locked-device key read (T003) — `flutter drive --driver=test_driver/integration_test.dart --target=tool/device/probes/locked_key_probe_test.dart -d <id>`

1. Run in debug (the `flutter drive` default), with the tool attached so the app is not suspended while locked. If output stops while the device is locked (the app was suspended), attach Xcode's debugger to `Runner` (Debug > Attach to Process) after launch and repeat; an attached debugger prevents suspension.
2. At `IZK-LOCK-NOW`, press the side button. The device must have a passcode and "Require Passcode: Immediately".
3. Wait for the probe; then unlock at `IZK-UNLOCK-NOW`.

**Pass:**
- `IZK-LOCKED-READ keyLocked`: never `keyAbsent` and never `EMPTY`;
- after unlock, `IZK-UNLOCKED-READ open`, then `IZK-CLEANED`.

If iOS does not revoke Keychain access within 90 s (behaviour varies by version), record that and repeat once with the device left locked for longer.

### B6. App-switcher snapshot (T004, ACC-10)

1. With synthetic balances on screen, open the app switcher (swipe up and hold) and take a screenshot with the side and volume buttons.
2. Background the app and lock and unlock the device.

**Pass:**
- the app card shows the opaque cover, not content;
- no content flashes on return before the reload completes;
- the B3 `SplashBoard` snapshot images show the cover.

Repeat on iOS 16 (the minimum since 2026-10-22).

### B7. Reinstall with a surviving Keychain item: orphan key (T003, ACC-10)

1. Create a dataset.
2. Delete the app from the home screen. On iOS the Keychain item survives uninstall.
3. Reinstall the same build and open it.

**Pass:**
- the app shows the unavailable/recovery state for an orphan key, **not** a silent new dataset over the old key;
- the explicit confirmed orphan-key reset completes (`resetOrphanKeys`);
- the app then offers creation as a separate step.

If the recovery screen is not built yet (T033), record "blocked by T033". The unit and emulator evidence for the path is the `deletion_scenarios` orphan-key scenario.

### B8. Real process death mid-commit (ACC-08) — `ios_kill_mid_commit.sh <id> [scenario:point …]`

Same probe and pass criteria as A7. The script sends `SIGKILL` to the Runner PID with `xcrun devicectl device process signal`.

**Power-loss approximation:** at `IZK-AT:afterReceiptBeforeCommit`, force-restart the iPhone (volume up, volume down, hold the side button). Then run the verify phase.

### B9. Offline relaunch (ACC-10)

Same as A8: airplane mode on, swipe the app away, relaunch.

### B10. Minimum OS (iOS 16; iOS 15 until 2026-10-22)

- On hardware, repeat B2, B3, B5 and B6.
- On a simulator, add the iOS 16 runtime (Xcode > Settings > Components) and run the B2 suites with `-d <simulator id>`. A simulator proves nothing about Keychain locking, backups or file protection; label it.

## 5. T036 (final packages)

After T035 freezes the release packages, repeat A1–A4, A7 and A8 and B1–B9 on the **final** builds. Record the package hashes, and compare them with the builds used here. Results go to `validation/privacy.md`.

**Pass:**
- no leakage, no automatic reset, no false deletion success;
- every initialization, reset and delete interruption still passes: the deletion suites plus A7/B8.

No simulator-only result substitutes for a physical one.

## 6. ACC-14 / T038 baseline performance

1. Declare the device, or its substitute, in `validation/performance.md` before measuring.
2. Charge to more than 80%, use the same room temperature, keep the screen on, turn airplane mode on, and close other apps. Record battery and thermal state; the scripts save `dumpsys battery` / `thermalservice` on Android.
3. Run the probe in profile: `tool/device/perf_probe_run.sh <id> perf-<device>`. This gives `perf.jsonl` with the cold open, full recalculation, warm overview read, commit, rebuild, history and preview timings on the 10,000-operation fixture.
   - **Pass (engineering targets):** warm overview read p95 < 300 ms, commit p95 < 500 ms.
4. **Release cold launches, Android:**
   1. Install the release APK.
   2. Create the 10,000-operation dataset in the app. A release-build seeding path does not exist yet; until one does, record this step as blocked rather than using a debug build.
   3. Run `tool/device/android_cold_launch.sh <serial> 10`. It records `am start -W` TotalTime and a screen recording per launch.
   4. **Pass:** each launch is interactive (balances, filters and review state visible, no stale total without a pending label) within 2 s, read frame-accurately from the recordings.
5. **Release cold launches, iOS:** run `xcrun xctrace record --template 'App Launch' --device <id> --launch -- com.izakat.mobile` ten times, or screen-record the launches. **Pass:** same as Android.
6. **Replay:** five full recalculations after warm-up (`recalc_full_fromDisk` in the probe), each ≤ 3 s. Or, if longer, progress shown within 300 ms, navigation acknowledged within 300 ms, and done within 30 s; check manually with a screen recording while triggering a backdated correction in the app.

## 7. Recording results

For each run, copy into the validation file:
- date;
- device role, model and OS build;
- build mode and hash;
- commit;
- each check's PASS/FAIL/MANUAL verdict, with the evidence folder name;
- deviations from this runbook.

Never paste pulled files, key material or screenshots that show content. Gates stay open until every row of their section passes.
