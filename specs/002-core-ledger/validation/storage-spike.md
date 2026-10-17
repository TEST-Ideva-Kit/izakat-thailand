# T003 encrypted storage spike: evidence

**Recorded:** 2026-10-10
**Scope:** `apps/mobile` only, using synthetic data. Nothing was committed. The T003 checkbox in `tasks.md` is still unticked and waits for review.

## Implementation under test

| File | Role |
| --- | --- |
| `lib/platform/key_store.dart` | `KeyStore` contract and `SecureKeyStore` (`flutter_secure_storage` 11.2.0). The key is 32 bytes from `Random.secure()`, stored as strict 64-character hex. Read results are separate: absent, locked, corrupt and failure; no default key is ever returned. Android `resetOnError: false`. iOS `unlocked_this_device` and not synchronizable. |
| `lib/platform/dataset_bootstrap.dart` | Untrusted non-financial marker (`format`, random `datasetId`, `generation`, derived `keyAlias`, `state`), written atomically by temp file plus rename. The bootstrap state machine is read-only on `open()`. Creation order: marker `initializing`, then key, then DB `createNew`, then marker `ready`. `resumeInitialization()` is an explicit action. Absence is decided only by ENOENT (`PathNotFoundException`); permission errors count as I/O failure. |
| `lib/features/ledger/data/encrypted_connection.dart` | A dedicated background isolate owns the native handle. In every build mode it checks that `PRAGMA cipher` is non-empty, then pins `chacha20`, applies `PRAGMA hexkey`, reads `application_id` (the encrypted page 1) and runs `PRAGMA quick_check`. Only after all checks pass is the handle served to Drift (`DriftIsolate.inCurrent` with `connect(singleClientMode: true)`). Failures return sanitized codes only. `openExisting` uses `OpenMode.readWrite`, so SQLite never creates a file. A process-wide path guard enforces one owner. |
| `pubspec.yaml` | `hooks.user_defines.sqlite3.source: sqlite3mc`, as in the Drift encryption guide. `integration_test` (Flutter SDK) was added as a dev dependency. It brings the SDK-pinned dev-only transitives `flutter_driver`, `fuchsia_remote_debug_protocol`, `sync_http` and `webdriver`. None of these ship in the app. |
| `test_driver/integration_test.dart` | The standard 3-line `integrationDriver()` harness. It is needed only for the profile-mode `flutter drive` run. |

## Commands and results

| # | Command (from `apps/mobile`) | Where it ran | Result |
| --- | --- | --- | --- |
| 1 | `flutter analyze` | macOS host | No issues found |
| 2 | `flutter test` | macOS host (Dart VM; the sqlite3 hook downloaded the macOS SQLite3MultipleCiphers binary) | 53 passed, 0 failed |
| 3 | `flutter test integration_test/encrypted_storage_test.dart -d emulator-5554` | **Android emulator** `Pixel_Fold` AVD (`sdk_gphone64_arm64`, Android 16 / API 36, arm64-v8a), debug build | 10 passed, 0 failed |
| 4 | `flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/encrypted_storage_test.dart -d emulator-5554` | Same **emulator**, profile build (AOT, asserts disabled) | All 10 passed (counter `+11` includes teardown) |
| 5 | `adb logcat -d` after run 4, searched for `hexkey`, `PRAGMA`, the synthetic marker, the table name, the key-alias prefix and the fixed synthetic wrong key | Emulator | 0 matches. The run's own `T003 mode=profile` line was present, which shows the log covered the run |
| 6 | `flutter build ios --release --no-codesign` (after removing stale `build/ios`) | macOS host | Success. `Runner.app/Frameworks` contains `sqlite3mc.framework` and no plain `sqlite3.framework` |
| 7 | `flutter build apk --release` | macOS host | Success. The APK contains only `lib/*/libsqlite3mc.so` (arm64-v8a, armeabi-v7a, x86_64) |

Runs 3 and 4 were repeated after the last production-code edit. The results above are from those final runs.

## Behaviors exercised

Columns: **H-fake** = host state machine with fake key store, file system and opener (`test/platform/`). **H-real** = host with real SQLite3MultipleCiphers, real files and a fake key store (`test/data/`). **Emu** = Android emulator with real Keystore-backed secure storage, real app-private directory and real cipher, in both debug and profile builds (`integration_test/`).

| Behavior | H-fake | H-real | Emu |
| --- | --- | --- | --- |
| 32-byte random key; distinct per dataset | yes | yes | yes |
| Marker written before key, key before DB, `ready` last | yes (ordered event log) | n/a | indirect (marker and alias checked) |
| Cipher guard rejects empty, null or blank `PRAGMA cipher` | yes (pure function) | yes | guard passed on device; DB header is not plaintext |
| Right key reopens committed synthetic rows | yes | yes | yes |
| No plaintext header, synthetic marker, table name or key hex in the DB file | n/a | yes | yes |
| Wrong key: `decryptionFailed`, file unchanged, `createDataset` refuses | yes | yes | yes |
| Absent key: `keyAbsent`, DB preserved | yes | yes | yes |
| Corrupt stored key value: `keyCorrupt` | yes | n/a | yes |
| Locked key: `keyLocked`, distinct from absent | yes (fake only) | no | **no** |
| Orphan DB (no marker): `orphanDatabase` | yes | n/a | yes |
| Orphan key (no marker or DB): `orphanKey`, not reused | yes | n/a | yes |
| Ready marker plus key, DB removed: `databaseMissing`, never recreated | yes | yes | yes |
| Untrusted marker (bad JSON, foreign alias, traversal ID, unknown state, generation 0, extra field): `markerInvalid` | yes | n/a | no |
| Interrupted initialization at each boundary: `interruptedInitialization`, then explicit resume | yes (5 boundary cases) | n/a | yes (marker-only boundary) |
| Resume never creates a key over existing DB content | yes | n/a | no |
| Valid-key corruption of page 1: unavailable (`decryptionFailed`) | n/a | yes | no |
| Valid-key corruption of a later page: `databaseCorrupt`, bytes preserved | yes | yes | yes |
| I/O failure (DB file `chmod 000`, dataset directory `chmod 000`): `ioFailure`, preserved, recovers after restore | yes | yes | yes |
| Single background owner (`alreadyOpen`, released on close) | yes | yes | yes |
| No key in state text or captured `print`/`debugPrint` output | yes | n/a | yes |

The host run found and fixed one real defect. `File.exists()` reported an unreadable dataset directory as absent, so an inaccessible dataset looked like a fresh install. Absence is now decided by ENOENT only.

## What remains unproven

- **Physical devices:** none were connected. All device evidence comes from one Android emulator, so it does **not** satisfy the ACC-09/ACC-10 physical-device requirement (Pixel 6a / Android 14, iPhone 11 / iOS 17).
- **iOS runtime:** the integration test has not run on any iOS device or simulator. No simulator runtime is installed, and CoreSimulator was unavailable during T001/T002. iOS Keychain behavior (`unlocked_this_device`, locked-device reads, `isCupertinoProtectedDataAvailable`, keychain items surviving app reinstall) is untested. The iOS evidence is limited to the unsigned release build bundling `sqlite3mc.framework`.
- **Locked key on a real platform:** this was exercised only with a fake. Android's default (non-biometric) storage has no comparable locked state, and the iOS locked state needs a passcode-locked physical device.
- **Release mode:** the guard ran in profile (AOT, asserts off) but not in release. `flutter drive` cannot attach to release builds. The guard uses no `assert` and no `kReleaseMode` branch, so behavior should be identical, but release mode itself was not run.
- **Minimum OS:** Android API 24 and iOS 15 were not run. Only API 36 was tested.
- **Plaintext-client inspection:** the evidence is byte scans plus failed keyless or wrong-key opens through SQLite3MultipleCiphers. No separate stock-SQLite client was used. The T004 file, WAL, temp, log, backup and network inspection is still open.
- **Hardware-level interruption:** "interruption" is simulated by failures injected at each boundary and by writing an `initializing` marker. No process kill or power loss was performed mid-write.
- **Distinguishing failures:** a wrong key and a damaged page 1 are indistinguishable by design (both are `decryptionFailed`). Both enter the unavailable state.
- **Not in scope here:** reset and deletion (`resetUnavailableDataset`, `deletionPending`) belong to T005. Until T005 lands, every unavailable state has no in-app reset path.
- `PRAGMA quick_check` runs on every open. Its cost against the 10,000-operation fixture is unmeasured (T035 performance).

---

# T004 native privacy and backup exclusion: evidence

**Recorded:** 2026-10-11
**Scope:** `apps/mobile` only, synthetic data only, nothing committed. The T004 checkbox in `tasks.md` stays unticked: its done-criteria require physical Android/iOS release builds, and none were available.

## Implementation under test

| File | Change |
| --- | --- |
| `android/app/src/main/AndroidManifest.xml` | `android:allowBackup="false"`, `android:fullBackupContent="@xml/backup_rules"`, `android:dataExtractionRules="@xml/data_extraction_rules"`. No `INTERNET` permission in `main` (only the `debug`/`profile` manifests have it, for the Flutter tool). |
| `android/app/src/main/res/xml/backup_rules.xml` | Legacy Auto Backup (API 30 and lower): exclude `file/izakat_dataset` and the whole `sharedpref` domain (`path="."`). |
| `android/app/src/main/res/xml/data_extraction_rules.xml` | Android 12+: the same two exclusions under both `<cloud-backup>` and `<device-transfer>`. The Android docs say that for apps targeting API 31+, on some manufacturers' devices `allowBackup="false"` disables cloud backup "but doesn't disable device-to-device transfers", so the transfer path is excluded explicitly. |
| `android/app/src/main/kotlin/com/izakat/mobile/MainActivity.kt` | `FLAG_SECURE` is set before `super.onCreate`. It blanks the recents thumbnail, screenshots and non-secure displays on every supported level (API 24+). `setRecentsScreenshotEnabled` (API 33+) was not used. **Trade-off:** ACC-12 screenshots of a release build will be black, so a capture procedure (for example a debug-only build flag) needs a separate decision. |
| `ios/Runner/AppDelegate.swift` | (1) Before the engine starts, and again on every scene activation and on entering background, creates `Library/Application Support/izakat_dataset` and sets `URLResourceValues.isExcludedFromBackup = true` (`NSURLIsExcludedFromBackupKey`) on the directory. Failures are silent and nothing is logged. (2) An opaque `systemBackground` cover view is added on `UIScene.willDeactivateNotification` and `didEnterBackgroundNotification`, and removed on `didActivateNotification`. Notifications are used so that `FlutterSceneDelegate`'s lifecycle forwarding is not overridden. `SceneDelegate.swift` is unchanged. |
| `lib/platform/privacy_cover.dart` | `PrivacyCover` widget. On `inactive`/`hidden`/`paused` it shows an opaque cover in the same frame. The child stays mounted but offstage and semantics-excluded, so drafts keep their state, and `PrivacyCover.allowsSubmission(context)` turns false. On the first `hidden`/`paused` it runs `onBackground` once (intended: settle the transaction, `DatasetBootstrap.close()`, drop view/key references). On `resumed` it runs `onForeground` (recheck key, reload) only after `onBackground` has finished, and removes the cover only after that. Callback errors are dropped without logging. This is not heap zeroization. *Update (2026-10-11, T022):* now wired in `lib/app/app.dart` through `MaterialApp.builder`, with `onBackground` = `StorageLifecycle.background` and `onForeground` = `StorageLifecycle.foreground`, plus a failure view with retry (T022 work by another agent; its evidence belongs to T022). At T004 time `main.dart` was still the counter shell. |
| `lib/features/ledger/data/encrypted_connection.dart` | After `quick_check`, the open guard applies `PRAGMA temp_store = MEMORY` and verifies it reads back `2`. Any other value fails the open (`ioFailure`). Temporary tables, indices and sort spills are therefore never written as files. Whether SQLite3MultipleCiphers encrypts temp files is not relied upon. |
| `integration_test/privacy_storage_test.dart` | Device probe (described below). |
| `test/platform/privacy_cover_test.dart` | 5 host widget tests: same-frame cover on `inactive`; background runs once; foreground waits for an in-flight close before revealing; draft survives; failing callbacks do not leave the app stuck; starting while not resumed starts concealed. |

### Official API evidence (iOS)

- `URLResourceValues.isExcludedFromBackup` (<https://developer.apple.com/documentation/foundation/urlresourcevalues/isexcludedfrombackup>): "True if resource should be excluded from backups". It is intended for "cache and other application support files which are not needed in a backup".
- "Optimizing Your App's Data for iCloud Backup" (<https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup>): to exclude a group of related files, "move those files into a directory and update the directory's `isExcludedFromBackup` resource value". The same page warns that the value "exists only to provide guidance to the system ... it's not a mechanism to guarantee those items never appear in a backup or on a restored device", and that "certain file operations can reset resource values". That warning is why the attribute is re-applied on every activation and backgrounding, and why iOS backup exclusion is **not** claimed as proven until an installed-device backup is inspected.
- `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, used by `KeychainAccessibility.unlocked_this_device` (<https://developer.apple.com/documentation/security/ksecattraccessiblewhenunlockedthisdeviceonly>): "Items with this attribute do not migrate to a new device. Thus, after restoring from a backup of a different device, these items will not be present." A restored database copy would therefore lack its key and open as `keyAbsent` (unavailable), not as data.
- Android sources: <https://developer.android.com/identity/data/autobackup> (allowBackup/D2D note; `cache`, `code_cache` and `no_backup` always excluded; a directory rule applies recursively) and <https://developer.android.com/identity/data/testingbackup> (the LocalTransport and D2D test procedure used below).

## Commands and results (T004)

All device rows ran on the **Android emulator** `Pixel_Fold` AVD (`sdk_gphone64_arm64`, Android 16 / API 36, Google Play image, build `BE2A.250530.026.D1`). During these runs the emulator crashed twice on the host and was restarted headless (`-no-window -gpu swiftshader_indirect`) with wiped synthetic userdata. Stalled first launches ("failed to attach / start timeout") were retried; no test was re-labelled.

| # | Command / procedure | Where | Result |
| --- | --- | --- | --- |
| 1 | `flutter analyze` | macOS host | No issues found |
| 2 | `flutter test` (whole suite, including the parallel domain work) | macOS host | 320 passed, 0 failed. `test/platform` + `test/data` alone: 105 passed. |
| 3 | `flutter test integration_test/privacy_storage_test.dart -d emulator-5554` | Emulator, debug | 4 passed (also passed in a combined run with the T005 suite) |
| 4 | `flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/privacy_storage_test.dart -d emulator-5554` | Emulator, profile (AOT) | All passed (`+4`). Log: `entries during transaction: [ledger.db, ledger.db-journal]`, `scanned=6 files under app data root, hits=0, new temp entries=0` |
| 5 | Same suite for T003, `--target=integration_test/encrypted_storage_test.dart`, after the `temp_store` change | Emulator, profile | All passed (`+11`) |
| 6 | `adb logcat -d` after the profile runs of T003, T004 and T005 (16 MiB buffer), searched for the runtime T004 marker prefix, the T003/T005 synthetic markers, `hexkey`, `PRAGMA`, `izakat.dataset.key` and `synthetic_probe` | Emulator | 0 matches. All three `T00x mode=profile` lines were present, which shows the buffer covered the runs. (In debug `flutter test` runs, Dart output goes over the VM service, not logcat, so those runs are not log evidence.) |
| 7 | `aapt2 dump permissions` / `dump xmltree` on `app-release.apk` | macOS host | Only `com.izakat.mobile.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (AndroidX internal). **No `android.permission.INTERNET`.** `allowBackup=false`, and both rule resources are compiled with the expected exclusions. |
| 8 | `flutter pub deps --no-dev --style=compact` searched for http/socket/grpc/dio/supabase/firebase/analytics/sentry | macOS host | No matches: no network client in the runtime graph |
| 9 | Release APK installed and launched; `/proc/net/{tcp,tcp6,udp,udp6}` filtered by the app uid (10218) | Emulator, release | 0 sockets |
| 10 | `dumpsys window windows` for `MainActivity` | Emulator, release | `fl=... SECURE ...` |
| 11 | `screencap -d <display0>` in foreground, then `KEYCODE_APP_SWITCH` and screencap of recents | Emulator, release | Foreground capture all black. Recents thumbnail black while the launcher UI renders normally. |
| 12 | Cloud backup: `bmgr transport com.android.localtransport/.LocalTransport`, `backup_local_transport_parameters is_encrypted=true`, `bmgr backupnow com.izakat.mobile` | Emulator, debug APK with a real encrypted dataset (kept with `--dart-define=T004_KEEP_DATASET=true`) | `Package com.izakat.mobile with result: Backup is not allowed`. `dumpsys package` flags lack `ALLOW_BACKUP`. |
| 13 | Device transfer, GMS path from the Android test doc: `backup_enable_d2d_test_mode 1`, `bmgr transport/init ...D2dTransport`, `bmgr backupnow` | Emulator, debug | Backup `Success`. `FullBackup_native` "measured" paths: `files/profileInstalled` and the planted `files/t004_backup_control.txt`, plus debug-only `app_flutter` assets and empty dirs. **No path under `files/izakat_dataset` and no CE `shared_prefs` file**, although `ledger.db`, `dataset.marker` and the three `FlutterSecure*.xml` files existed. Restore via reinstall failed with `[D2dTransport] Can't restore from D2d Transport` (no second device), so this path proves inclusion/exclusion at backup time only. |
| 14 | Device-transfer mode with restore: LocalTransport with `is_device_transfer=true`, synthetic files planted via `run-as` in `files/izakat_dataset/` and `shared_prefs/`, plus a control file. Debug-only `app_flutter` removed so the 76 MB kernel blob did not exceed the quota (first attempt: `Size quota exceeded`). Then `bmgr backupnow`, `pm clear`, `bmgr restore 1 com.izakat.mobile`. | Emulator, debug | Backup `Success`, restore `restoreFinished: 0`. Restored files: **only** `files/profileInstalled` and `files/t004_backup_control.txt` (content intact). Dataset directory and secure-storage prefs were **not restored**. |
| 15 | Secure-storage prefs and DB file inspected via `run-as` | Emulator, debug | No 64-hex run (plaintext key) in `FlutterSecureStorage.xml`. DB starts with random bytes, not `SQLite format 3`. The marker holds only format/ID/generation/alias/state. |
| 16 | `flutter build apk --release` | macOS host | Success (50.6 MB, debug-signed by decision). An earlier attempt run while the emulator was booting failed with no captured cause; three later runs passed. |
| 17 | `flutter build ios --release --no-codesign` with the new `AppDelegate.swift` | macOS host | Success (16.4 MB). Frameworks: `App`, `Flutter`, `objective_c`, `sqlite3mc`. |

`integration_test/privacy_storage_test.dart` on the device checks the following. It creates a real encrypted dataset in the production location (`files/izakat_dataset`). It verifies `PRAGMA temp_store = 2`. It inserts 12,000 rows carrying a marker generated at runtime, about 3 MB, which exceeds the default 2 MB page cache so pages spill. **Inside the open transaction** it scans every regular file under the app data root for the marker and the key hex, and scans the dataset directory additionally for the table name and the plaintext SQLite header. It repeats both scans after commit, after a large `ORDER BY` and after close. It checks that no new temp-directory entries appeared. It checks that a keyless open fails. Finally it drives `PrivacyCover` through `inactive → hidden → paused`: the cover is shown, the real connection is closed and the path is released. Through `resumed` it reopens and reads the 10 committed rows before revealing.

## What remains unproven (T004)

- **Physical devices and release-mode device runs:** none. Pixel 6a / Android 14 and iPhone 11 / iOS 17 were not available. Release mode on the emulator was exercised only for the manifest, permission, socket, `FLAG_SECURE` and recents checks. The storage/privacy probe ran in debug and profile (`flutter drive` cannot attach to release).
- **Minimum OS:** no API 24 image is installed. The only other image, `android-30` x86, cannot run on this arm64 host, and none was downloaded. iOS 15 was not run.
- **Real cloud backup and restore:** only LocalTransport was used. No Google account or Drive backup was made, and no real transfer between two devices.
- **D2D restore:** the GMS `D2dTransport` cannot restore on one emulator. Restore was proven only through LocalTransport in device-transfer mode.
- **Legacy (API ≤ 30) Auto Backup** with `backup_rules.xml`: not exercised. `allowBackup=false` disables it there.
- **iOS runtime:** nothing ran. Unproven: iCloud/Finder backup exclusion of the directory, attribute persistence, the cover appearing in the app-switcher snapshot, the Dart cover/close/reopen on iOS, Keychain behavior after restore, and the effect of iOS file protection. The evidence is the unsigned release build plus the Apple API documentation above, which itself does not guarantee exclusion.
- **Real lifecycle:** the Dart cover was driven by synthetic `AppLifecycleState` events. The OS-level snapshot cover on Android is `FLAG_SECURE`, verified by `dumpsys` and screencap. Timing of a Flutter-painted cover before an OS snapshot is not claimed.
- **Network traffic capture:** no packet capture. The evidence is the absence of `INTERNET` in the release manifest, no network packages in the runtime dependency graph, and zero sockets for the release uid during one launch of the shell app. The release app is still the T002 counter shell, so ledger code paths in a release build were not exercised for network use.
- **App integration:** *Update (2026-10-11):* `PrivacyCover` is now wired in `lib/app/app.dart` (T022) to the storage lifecycle. Encrypted drafts now exist (T019) and live only in the encrypted database, but ACC-10's "unprotected OS restoration contains no drafts" is still not tested on a device.

---

# T005 scoped deletion and unavailable-dataset reset: evidence

**Recorded:** 2026-10-11
**Scope:** as above. The T005 checkbox stays unticked: its done-criteria include "every Phase 1 exit criterion passes", and the physical-device, iOS, minimum-OS and real backup/restore criteria do not.

## Implementation under test

| File | Role |
| --- | --- |
| `lib/platform/dataset_deletion.dart` | `DatasetDeletion` takes only the file system and key store. **It has no opener dependency, so it cannot open or decrypt the database.** `inspect()` reads the marker, directory listing and aliases, and returns `empty` / `identified` / `deletionPending` / `identityConflict` / `storageUnavailable` plus an opaque `DatasetDeletionToken` (marker dataset ID + generation, the file system's fixed directory path, the derived key alias). `deleteLocalDataset(confirmation, owner:)` is normal deletion: it quiesces by closing the bootstrap after the pending marker is written. `resetUnavailableDataset(token, confirmation)` uses the same state machine without any open. Outcomes: `complete`, `deletionPending`, `recoveryConflict`, `storageUnavailable`. |
| State machine | (1) The confirmation identity must equal the token. (2) Token scope: valid 32-hex ID, generation ≥ 1, alias equal to `datasetKeyAlias(id, gen)` with the app prefix, absolute normalized directory with no `..`, equal to the fixed directory. (3) The marker is re-read and must carry the same ID, generation and alias. (4) Write the `deletionPending` marker. (5) Quiesce. Refuse (`deletionPending`) while this process still owns a connection to the DB path (`NativeEncryptedDatabaseOpener.isOwned`). (6) For each directory entry except the marker, in sorted order: re-check the token against the marker (must be `deletionPending`), then delete. Links are unlinked, not followed. Subdirectories are deleted without following links. (7) Re-check, delete only the token's key alias. (8) Verify absence: no entries, `DatabaseFiles.none`, key reads `KeyAbsent` and is not listed. (9) Re-check, delete the marker, verify it is missing, then return `complete`. A missing marker with nothing left verifies as `complete` without any destructive step; with remnants it is a `recoveryConflict`. |
| `lib/platform/dataset_bootstrap.dart` | `DatasetLifecycle.deletionPending` and `DatasetUnavailableReason.deletionPending`. `open`, `createDataset` and `resumeInitialization` all refuse a pending marker. `DatasetFileSystem` gains `directoryPath`, `datasetEntries`, `deleteEntry` (rejects empty, `.`, `..`, separators and the marker name) and `deleteMarker`. The directory itself is kept, so the iOS exclusion attribute survives. `DatasetMarker.isValidDatasetId` was added. |
| `lib/platform/key_store.dart` | `KeyStore.delete(alias)` → `deleted` / `locked` / `failed`. `SecureKeyStore` refuses aliases without the app prefix. |
| `lib/features/ledger/data/encrypted_connection.dart` | `NativeEncryptedDatabaseOpener.isOwned(path)`. |
| `test/support/deletion_scenarios.dart` | 12 real-file scenarios shared by the host suite (fake key store) and the device suite (platform secure storage). |
| `test/support/interrupting_storage.dart` | Decorators that stop at the n-th destructive step (marker write, entry delete, key delete, marker delete). |
| `test/platform/dataset_deletion_test.dart` | 36 fake-storage state-machine tests. |
| `test/data/dataset_deletion_io_test.dart` | The 12 scenarios over real files and real SQLite3MultipleCiphers on the host. |
| `integration_test/dataset_deletion_test.dart` | The 12 scenarios on a device, plus a build-mode line. |

## Commands and results (T005)

| # | Command | Where | Result |
| --- | --- | --- | --- |
| 1 | `flutter test test/platform/dataset_deletion_test.dart test/data/dataset_deletion_io_test.dart` (inside the 105 `test/platform` + `test/data` total) | macOS host | All passed |
| 2 | `flutter test integration_test/dataset_deletion_test.dart -d emulator-5554` | Emulator (API 36), debug | 13 passed |
| 3 | `flutter drive --profile ... --target=integration_test/dataset_deletion_test.dart -d emulator-5554` | Emulator, profile | All passed (`+14` including teardown), `T005 mode=profile` |
| 4 | Logcat scan after the profile run (T004 row 6) | Emulator | 0 matches for the synthetic marker, alias prefix, `hexkey` or `PRAGMA` |

## Behaviors exercised (T005)

H-fake = `test/platform`, H-real = `test/data` (real files and cipher, fake key store), Emu = Android emulator (real files, cipher and Keystore-backed secure storage; debug and profile).

| Behavior | H-fake | H-real | Emu |
| --- | --- | --- | --- |
| Normal deletion of an open dataset: DB, journal/WAL/SHM, temp/super-journal leftovers, key, marker removed in order; absence verified; directory kept | yes | yes | yes |
| Deletion never opens the DB (opener call count unchanged; no opener dependency) | yes | structural | structural |
| After `complete`, `open()` is `DatasetEmpty`; replacement only through explicit `createDataset()` with a new ID | yes | yes | yes |
| Unavailable reset without opening: absent / corrupt / wrong key, valid-key corruption, I/O-failing opener, `databaseMissing`, interrupted initialization | yes (7 cases) | wrong, absent key and corruption | wrong, absent key and corruption |
| Open connection still owned: `deletionPending`, bytes preserved, other opens refused, resume after close | n/a | yes | yes |
| Locked key on delete: `deletionPending`, resumes after unlock | yes (fake only) | no | no |
| Interruption at **every** boundary (pending-marker write, each of 5 entry deletions, key, marker), then a new process sees `deletionPending` for open/create/resume; resume with the same token completes | yes (7 boundaries) | yes (8 boundaries) | yes (8 boundaries) |
| Interruption before the pending marker lands: `storageUnavailable`, nothing removed | yes | yes | yes |
| Lost result after marker removal verifies as `complete` without writes | yes | no | no |
| Stale token after a replacement generation: `recoveryConflict`, new dataset and its rows intact | yes | yes | yes |
| Forged tokens (foreign alias, another generation's alias, traversal/relative/other directory, traversal ID, generation 0): `recoveryConflict`, nothing changed | yes | 4 forms | 4 forms |
| Changed / inconsistent / missing marker identity: `recoveryConflict`, files and key preserved | yes | yes | yes |
| Marker swapped to another identity mid-deletion: stops before the next destructive step | yes | no | no |
| Surviving pending marker never deletes another generation's key | yes | yes (stale-token case) | yes |
| Unwritable directory (`chmod 500`): `storageUnavailable`, preserved, completes after restore | n/a | yes | yes |
| Symlinks to outside files and directories are unlinked without following them | n/a | yes | yes |
| `deleteEntry` refuses `..`, `.`, empty, separators and the marker name | n/a | yes | yes |

Defect found and fixed while writing the real-file suite: a stale `dataset.marker.tmp` is consumed by the pending-marker write (same temp name), so it never reaches the entry loop. The fake had modeled it as a separate entry, so the fixtures were aligned with real behavior.

## What remains unproven (T005), and the Phase 1 gate

- **Phase 1 gate: NOT closed.** T003–T005 code passes on the host and on one API 36 emulator. Unmet exit criteria: physical Pixel 6a / Android 14 and iPhone 11 / iOS 17, minimum OS (API 24, iOS 15), any iOS runtime, release-mode device runs of the storage suites, real cloud/device-transfer backup and restore, and real locked-key behavior. Per tasks.md, downstream integration remains blocked until these pass or the gate is formally revised.
- **Interruption** is simulated by a step counter that throws instead of performing the n-th destructive call. No process kill or power loss occurred between a delete and its return.
- **No forensic erasure:** files are unlinked and the Keystore/Keychain item is deleted through platform APIs. Flash remanence is not addressed or claimed.
- **Orphan states without a valid marker** (`orphanDatabase`, `orphanKey`, `markerInvalid`) get no token, so in-app reset is refused (`identityConflict`), as the contract requires. Users in those states need recovery assistance; no in-app path exists.
- **Cross-process ownership:** `isOwned` is per process. A second process holding the DB open is not detected (single-process app assumption).
- **iOS deletion:** Keychain delete and file unlink on iOS were not run.

---

# Security review fixes (lib/platform/** and iOS AppDelegate)

**Recorded:** 2026-10-11, during T020. A read-only security review of `lib/platform/**` and the native files returned REQUEST_CHANGES. Each item got a regression test written first; the compile failures (missing APIs) and, for the race items, behavioral failures were seen before the fix (with the new lock temporarily disabled, the double-create, concurrent open/create and deletion-vs-open tests failed; restored). Nothing was committed. Device evidence is the Android emulator only; nothing ran on iOS.

| # | Finding | Fix | Tests |
| --- | --- | --- | --- |
| 1 (HIGH) | Orphan keys (no marker, no files, app-owned alias) were unrecoverable in-app: `orphanKey` forever, `inspect()` gave `identityConflict` with no token. Reachable via iOS reinstall, a double-tapped create, or an Android delete that did not reach disk. | `DatasetDeletion.inspect()` now reports `orphanKeys` with an opaque `OrphanKeyToken` when there is no marker, `datasetEntries()` is empty, `databaseFiles()` is `none`, and **every** alias matches `^izakat\.dataset\.key\.[0-9a-f]{32}\.g[1-9][0-9]*$`. `resetOrphanKeys(token, OrphanKeyConfirmation(token))` re-checks that scope before each deletion (marker absent, no entries, no DB files, no alias outside the token), deletes exactly the inspected aliases, verifies `KeyAbsent` and absence from the listing, and opens nothing. Any other unidentified state still yields no token. `contracts/ledger.md` recovery wording updated (minimal). | `test/platform/dataset_deletion_test.dart` (reset, scope changes → `recoveryConflict` with state preserved, mismatched confirmation, interrupted reset resumes); `test/support/deletion_scenarios.dart` "orphan key after reinstall" (host real files + **emulator** Keystore-backed storage); lifecycle scenario in `test/support/lifecycle_scenarios.dart` (host + emulator). The existing "keys without a valid marker" test now uses a key next to DB files, plus a foreign-shaped alias, for the `identityConflict` case. |
| 2 (MEDIUM) | No single-flight guard: open/create/resume and deletion could race; a double create left an orphan alias; an open that read `ready` before `deletionPending` could still return `DatasetOpen` after deletion was confirmed. | `DatasetBootstrap` runs open/create/resume on one lock (`runExclusive`) and a repeated call of the same operation while it is in flight returns the same future. `deleteLocalDataset`, `resetUnavailableDataset` and `resetOrphanKeys` accept `owner:` and run under its lock, quiescing (`quiesce` callback, then `owner.close()`) after writing `deletionPending`. `close()` does not take the lock. | `dataset_bootstrap_test.dart` (double-tap create → one dataset, one key write; concurrent open/create serialized); `dataset_deletion_test.dart` (an open that verified the DB before deletion started is closed by deletion; later open is `DatasetEmpty`). |
| 3 (LOW) | `PrivacyCover` removed the cover even when `onBackground`/`onForeground` threw. | The cover is removed only after a **successful** foreground pass. On failure content stays concealed and an optional `failure` widget replaces the cover; the next `resumed` event or `PrivacyCover.retryForeground(context)` retries. Errors are still never logged. | `privacy_cover_test.dart`: the old "failing callbacks do not leave the app stuck" test (which asserted the cover was removed) is replaced by "a failed foreground pass keeps content concealed" (retry button) and "a later resume retries a failed foreground pass". |
| 4 (LOW) | Android write/delete verification reads the plugin's in-memory state (`SharedPreferences.apply()`), not disk; the docs implied durability. | Doc comments on `KeyStore.write`/`delete` and `SecureKeyStore` now state that no on-disk durability is claimed on Android (confirmed in `flutter_secure_storage` 11.2.0 `FlutterSecureStorage.java`: `writeUnsafe` and `delete` call `editor.apply()`), and that a resurrected key surfaces as an orphan key with the confirmed reset of item 1. | Documentation only. **Not done:** an emulator kill-immediately-after-write/delete probe. It needs a harness that SIGKILLs the app within the `apply()` window and relaunches it, which `flutter test`/`flutter drive` cannot do; left open. |
| 5 (NIT) | iOS backup exclusion failed silently. | `AppDelegate.swift` registers method channel `com.izakat.mobile/backup_exclusion` (`datasetDirectoryExcluded`), which re-applies `isExcludedFromBackup` and returns whether it reads back as `true` from a fresh URL (only a Bool crosses the channel; nothing is logged). Dart `PlatformBackupExclusion` calls it on iOS (any error → `false`); Android relies on the manifest rules and returns `true`. `DatasetBootstrap.createDataset` and `resumeInitialization` return `ioFailure` before writing a marker, key or database when exclusion is not confirmed. | `dataset_bootstrap_test.dart` (refused while not excluded, no writes; resume refused). iOS: only `flutter build ios --release --no-codesign` compiles the Swift (see below); the channel never ran. |
| 6 (NIT) | Missing tests. | `datasetSecureStorage` is the one production `FlutterSecureStorage` configuration; `SecureKeyStore` defaults to it and both integration suites use it. | `key_store_test.dart`: `PlatformException` → `KeyLocked`/`locked` when protected data is unavailable, else failure, including a throwing availability check; delete refuses foreign aliases without touching storage; shared-configuration check. `encrypted_connection_test.dart`: a plaintext SQLite file at the dataset path is rejected in both open modes and left byte-identical (already correct; kept as a regression). Concurrent create and orphan-key-after-reinstall tests as above. |

Results: `flutter analyze` clean; `flutter test` 435/435 on the host (includes `test/platform` 94); emulator debug and profile runs of `dataset_deletion_test` (25 tests, including the orphan-key scenario and the T020 lifecycle scenarios) and `encrypted_storage_test` passed (see `repository.md` for the commands and the logcat scan). `flutter build ios --release --no-codesign` succeeded with the new Swift channel (compile-only evidence); `flutter build apk --release` succeeded.

---

# T035 runs on an iOS simulator and an Android API 24 emulator (2026-10-11)

**iOS 18.6 simulator (iPhone 16, debug only) — not physical-device evidence.** **Android 7.0 / API 24 emulator (AVD `Izakat_API24`, arm64-v8a) — not physical-device evidence.** Full results are in `automated.md`.

## iOS simulator

These are the first runs of the storage suites on any iOS runtime.

| Suite | Result | What it shows on the simulator |
|---|---|---|
| `encrypted_storage_test` | PASS (10) | Key in the simulator Keychain through `SecureKeyStore`; cipher guard; wrong or absent key unavailable; plaintext refusal; an I/O failure is `ioFailure` and preserved |
| `privacy_storage_test` | PASS (3) | The `com.izakat.mobile/backup_exclusion` channel ran. `isExcludedFromBackup` read back `true`, so dataset creation was allowed. PrivacyCover conceals content and the app-file scan finds no markers |
| `dataset_deletion_test` | PASS (29) | Deletion, reset, orphan-key reset and the T020 lifecycle scenarios with Keychain deletes and file unlinks |

**First-run failure, fixed in the test harness only.**
- **Cause:** the failure tests changed permissions with `Process.run('chmod')`, which iOS forbids. That failed 1 test and then 28.
- **Fix:** `test/support/posix_mode.dart` calls libc `chmod` through `dart:ffi`.
- **Re-verified:** the suites were rerun on Android API 36 (debug and profile), on API 24 and on the host, all passing.
- No product code changed.

**Still unproven on iOS:**
- a physical device;
- iOS 15, because its simulator runtime is unsupported on this host;
- profile or release mode, which simulators do not run;
- data-protection classes and locked-device Keychain behaviour, which a simulator does not enforce like a device;
- real iCloud or device-transfer backup;
- an OS kill mid-commit.

## Android API 24 emulator

| Suite | Debug | Profile |
|---|---|---|
| `encrypted_storage_test` | PASS (10) | PASS |
| `privacy_storage_test` | PASS (3) | PASS |
| `dataset_deletion_test` | PASS (29) | PASS |

**What it shows:**
- `libsqlite3mc.so` loads and the chacha20 cipher guard passes on API 24 bionic.
- `flutter_secure_storage` 11.2.0 stores and reads the dataset key through the Android Keystore on API 24, including across `am force-stop` (lifecycle phases in `automated.md`).
- Android 12+ `dataExtractionRules` do not apply on API 24; `allowBackup=false` and the legacy `fullBackupContent` rules govern there.

**Still unproven:**
- backup and restore on API 24 (`adb backup` and real device transfer);
- physical API 24 hardware;
- locked-key behaviour.

**Phase 1 gate:** still not closed. These runs remove "any iOS runtime" and "minimum Android API 24" from the list of unrun items, but only as simulator and emulator evidence. Physical devices and iOS 15 remain.
