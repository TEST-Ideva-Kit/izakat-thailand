# Approved packages: installation, privacy checks and adapters (T028, T029)

**Date:** 2026-10-22 | **Tasks:** T028 (image source only), T029 (delivery and import) | **Evidence level:** host, plus a release APK manifest inspection. No emulator, simulator or device ran the adapters.

**Authority:** user decision 3 of 2026-10-22 ([../../user-decisions-2026-10-22.md](../../user-decisions-2026-10-22.md)) approves `image_picker`, `file_selector` and `share_plus` only, each subject to licence, on-device and no-`INTERNET` checks. `receive_sharing_intent` (share intake), `photo_manager` (discovery), `pdf` and every OCR package stay **not approved** and were not installed.

## Pins and pub.dev checks

Checked on 2026-10-22 through the pub.dev API (`https://pub.dev/api/packages/<name>`, `/publisher`, `/score`) and package pages. Each version is the latest published one, and its SDK constraints are satisfied by the vendored Flutter 3.47.7 / Dart 3.13.5.

| Package | Pin | Publisher (verified) | Licence | SDK constraint | Mobile platforms | Published |
|---|---|---|---|---|---|---|
| `image_picker` | `1.2.4` | flutter.dev | BSD-3-Clause; the Android and iOS implementations add an Apache-2.0 notice (`aFileChooser`) | Dart `^3.11.0`, Flutter `>=3.41.0` | Android SDK 24+, iOS 13+ | 2026-10-06 |
| `file_selector` | `1.1.0` | flutter.dev | BSD-3-Clause (`file_selector_android` adds the Apache-2.0 `aFileChooser` notice) | Dart `^3.9.0`, Flutter `>=3.35.0` | Android SDK 21+, iOS 12+ | 2025-11-21 |
| `share_plus` | `13.3.1` | fluttercommunity.dev | BSD-3-Clause | Dart `>=3.10.0 <4.0.0`, Flutter `>=3.38.1` | Android (Java 17, AGP ≥ 8.12.1, Gradle ≥ 8.13), iOS 13+ | 2026-10-01 |

The app's minimums (Android API 24, iOS 15.0, AGP 9.1.0, Gradle 9.3.1, Java 17 target) satisfy all three. (The iOS minimum moved to 16.0 on 2026-10-22 for the OCR spike, [ocr-spike.md](ocr-spike.md); all three still fit.)

**Licence notices.** Flutter bundles every package licence into `assets/flutter_assets/NOTICES.Z`. In the release APK built below, NOTICES lists `image_picker` (including the Android and iOS implementation text), `file_selector`, `file_selector_ios`, `file_selector_platform_interface`, `share_plus`, `share_plus_platform_interface`, `cross_file`, `uuid`, `mime`, `http`, `url_launcher_*` and the Apache-2.0 `aFileChooser` notice. All licences are permissive (BSD-3-Clause, Apache-2.0, MIT for `uuid`).

### Transitive additions (`flutter pub get`, 26 lock entries)

Runtime closure (`dart pub deps --no-dev`) before and after:

| Added package | Pulled in by | Licence | Note |
|---|---|---|---|
| `image_picker_android` 0.8.13+25, `image_picker_ios` 0.8.13+12, `image_picker_platform_interface` 2.11.2, `image_picker_for_web` 3.1.1, `image_picker_linux` 0.2.2, `image_picker_macos` 0.2.2+1, `image_picker_windows` 0.2.2 | `image_picker` | BSD-3-Clause (+ Apache-2.0 notice) | Federated implementations; only Android and iOS have native code in the mobile builds. |
| `file_selector_android` 0.5.2+11, `file_selector_ios` 0.5.3+7, `file_selector_platform_interface` 2.7.0, `file_selector_linux` 0.9.4+1, `file_selector_macos` 0.9.5+2, `file_selector_web` 0.9.5, `file_selector_windows` 0.9.3+6 | `file_selector` | BSD-3-Clause (+ Apache-2.0 notice) | As above. |
| `share_plus_platform_interface` 7.2.0 | `share_plus` | BSD-3-Clause | |
| `cross_file` 0.3.5+5 | all three | BSD-3-Clause | `XFile`. |
| `flutter_plugin_android_lifecycle` 2.0.35 | `image_picker_android` | BSD-3-Clause | |
| `mime` 2.1.0 | `share_plus`, `image_picker_for_web` | BSD-3-Clause | |
| `uuid` 4.6.0, `fixnum` 1.1.1 | `share_plus_platform_interface` | MIT, BSD-3-Clause | |
| `http` 1.6.0, `http_parser` 4.1.2 | `image_picker_platform_interface`, `file_selector_platform_interface` | BSD-3-Clause | **Name matches the release-scope network list.** `image_picker_platform_interface` imports it only in `picked_file/html.dart`, behind `if (dart.library.js_interop)` (web); `file_selector_platform_interface` declares it but imports it nowhere in `lib/`. No iZakat file imports it. |
| `url_launcher_linux` 3.2.3, `url_launcher_platform_interface` 2.3.2, `url_launcher_web` 2.4.3, `url_launcher_windows` 3.1.6 | `share_plus` | BSD-3-Clause | **Names match the release-scope list.** share_plus's Linux, Windows and web fallbacks (mailto). No Android or iOS url_launcher implementation is in the closure. No iZakat file imports them or calls `launchUrl`. |

## Release-scope test update (deliberate, three packages only)

`test/release_scope_test.dart`:

- `_authorizedDirect` gains exactly `image_picker`, `file_selector` and `share_plus`.
- The forbidden-package check now passes only through `_approvedTransitive`: `http` is allowed while its only dependents are the two flutter.dev platform interfaces, and each `url_launcher_*` while its only dependents are `share_plus` (and, for the platform interface, the three url_launcher fallbacks). Any other dependent, any other forbidden name, or any Android/iOS url_launcher package fails. The set of `url_launcher*` names in the closure is pinned to the four above. A negative self-check proves `http <- [mobile]`, `url_launcher_android <- [share_plus]` and `dio` are rejected.
- The `lib/` network check additionally bans `package:url_launcher`, `launchUrl` and `ShareParams(... uri:`; the existing socket, `HttpClient`, `package:http` and analytics bans are unchanged.
- New: no Android plugin in `.flutter-plugins-dependencies` declares `INTERNET`, `ACCESS_NETWORK_STATE`, `CAMERA`, `READ_MEDIA_*`, `READ/WRITE/MANAGE_EXTERNAL_STORAGE` or `ACCESS_MEDIA_LOCATION` in its source manifest, and the app's main manifest declares no `uses-permission` at all.

## Android: release APK merged manifest

`flutter build apk --release` with `JAVA_HOME` set to JDK 24 for the command only: built `build/app/outputs/flutter-apk/app-release.apk` (71.6 MB, SHA-256 `19fc554e5e60672a532c3cfbb02fa505224ac4e2c634acff3bd296dc70f67a1f`). Inspected with build-tools 36.0.0 `aapt2 dump permissions` / `dump xmltree`, and the merged manifest `build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml` was diffed against the previous release build (2026-10-14).

**Permissions (unchanged):** the only permission is the AndroidX `com.izakat.mobile.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (signature-level, own package), present before. **No `android.permission.INTERNET`**, no `ACCESS_NETWORK_STATE`, no `CAMERA`, no `READ_MEDIA_*` or storage permission. `<queries>` is unchanged (only `PROCESS_TEXT`). No `tools:node="remove"` was needed.

**Components added by the packages:**

| Component | From | Exported | Purpose |
|---|---|---|---|
| `<provider>` `io.flutter.plugins.imagepicker.ImagePickerFileProvider`, authority `com.izakat.mobile.flutter.image_provider`, paths `cache-path .` | image_picker_android | no (`grantUriPermissions`) | Hands the camera app a cache file URI for the photo. |
| `<service>` `com.google.android.gms.metadata.ModuleDependencies`, `enabled="false"`, meta-data `photopicker_activity:0:required` | image_picker_android | no, disabled | A marker that asks Google Play services to install the backported system photo picker on Android 11–12. It runs no iZakat code; any module download is done by Play services, not the app. |
| `<provider>` `dev.fluttercommunity.plus.share.ShareFileProvider`, authority `com.izakat.mobile.flutter.share_provider`, paths `cache-path share_plus/` | share_plus | no (`grantUriPermissions`) | Grants the chosen share target read access to the copy. |
| `<receiver>` `dev.fluttercommunity.plus.share.SharePlusPendingIntent`, action `EXTRA_CHOSEN_COMPONENT` | share_plus | no | Receives the chosen target to report "delivered" or "dismissed". |

file_selector_android and flutter_plugin_android_lifecycle add nothing to the manifest.

## iOS

`ios/Runner/Info.plist` gains `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` (English), as image_picker's documentation requires (the photo-library key is required by App Store policy even though `PHPickerViewController` with `requestFullMetadata: false` asks for no permission). The project has no `.lproj` localisation of `InfoPlist.strings`, so no Thai text was added; localising the permission prompts is left for the Thai review (T025). No entitlement was added: no network, iCloud or App Group capability. `flutter build ios --release --no-codesign` succeeded (`build/ios/iphoneos/Runner.app`, 24.0 MB, unsigned, so no entitlements; the plugins are linked through Swift Package Manager) and the built `Info.plist` carries both keys. No simulator or device ran it.

## Plugin behaviour read from the pinned sources

| Package | Behaviour (pinned version) | Adapter consequence |
|---|---|---|
| image_picker_android | Gallery: Android photo picker (13+, Play-services backport on 11–12, else `ACTION_GET_CONTENT`), copied to `<cache>/<uuid>/<name>`. Camera: `ACTION_IMAGE_CAPTURE` into `File.createTempFile` in the cache; `CAMERA` is requested only if the app declares it (it does not). Process death during a pick is reported through `retrieveLostData`. Error codes: `camera_access_denied`, `no_available_camera`, `already_active`. | Delete the returned copy; delete lost-data copies before each pick. |
| image_picker_ios | `PHPickerViewController` (no permission); the image is written to `NSTemporaryDirectory()`. Error codes: `photo_access_denied`, `photo_access_restricted`, `camera_access_denied`, `camera_access_restricted`. `retrieveLostData` is unsupported (throws). | Delete the returned copy; ignore lost-data errors. |
| file_selector_android | Storage Access Framework. Reads the whole file into memory (`byte[size]`) and also copies it to `<cache>/<uuid>/<name>`; returns nothing when the provider does not report a size. | Stream the bytes, delete the copy after reading; an unreported size reads as "cancelled" (limitation). |
| file_selector_ios | `UIDocumentPickerViewController` with `asCopy: true` (copy in the app's temporary directory). | Delete the copy after reading. |
| share_plus (Android) | Copies each file to `<cache>/share_plus/<name>` for its FileProvider and clears that folder only at the start of the next share. Waits for the chooser to close; `""` = dismissed, a component name = chosen, `unavailable` when no activity result is possible. | Delete iZakat's `outbox/tmp/<name>` and the plugin's copy when the sheet returns. |
| share_plus (iOS) | `UIActivityViewController` on the given file URL; needs `sharePositionOrigin` on iPad. | Pass a 1×1 origin rect. |

## Adapters and wiring

| Port | Adapter | Rules enforced (host-tested) |
|---|---|---|
| `ImageSourcePort` (gallery, camera) | `lib/features/capture/adapters/image_picker_source.dart` (`ImagePickerSource.gallery()` / `.camera()`) | `requestFullMetadata: false`, no resize or re-encode; 15 MiB cap checked from the file length before reading (exactly 15 MiB accepted); media type from leading bytes only (JPEG, PNG, WebP, HEIC/HEIF brands), otherwise `failed`; picker copy deleted for every result; lost-data copies deleted before each pick and never imported; `*_access_denied`/`*_restricted` → `permissionDenied`, `no_available_camera` and a missing plugin → `unavailable`, `null` → `cancelled`, anything else → `failed`. The pickers report no "limited" or "revoked" state, so those outcomes are not produced. |
| `ExportDeliveryPort` | `lib/features/recovery/adapters/share_sheet_delivery.dart` (`ShareSheetDelivery`, production `forPlatform`) | Only `isDeliverableName` names (no path, no leading dot); bytes written to `izakat_dataset/outbox/tmp/<name>` (replacing any stale file), shared with the port's MIME type, then that file and the Android plugin copy are deleted whatever the result; success → `delivered`, dismissed → `cancelled`, no result available → `delivered` (the sheet was shown with the file), missing plugin → `notAvailableInThisBuild`, error → `failed`. Backups are the verified encrypted container; CSV is still built in memory only after the acknowledgement (unchanged `ReportService`). A file left by a termination mid-hand-off is removed by the existing launch sweep of `outbox/tmp/`. |
| `DocumentImportPort` | `lib/features/recovery/adapters/file_selector_import.dart` (`FileSelectorImport`) | Any file type may be chosen (the stager validates); the result is a single-subscription stream that deletes the picker copy when it is done, fails or is cancelled; `null` → `cancelled`, missing plugin → `unavailable`, error → `failed`. |
| Restore staging | `RestoreStager.stage` | New size cap `maxBackupContainerBytes` = 1 GiB, enforced while copying with `takeWhile`, so the source is cancelled at the first chunk over the cap; the candidate is reported `notABackup` and staging is removed. The copy runs in a static helper: a closure capturing the stager would be captured by the `Isolate.run` payload check and fail to send (caught by the existing V7 test "no space at validate", which failed until this was fixed). |

`AppDependencies.production()` passes the four adapters to `compose`, which now uses one delivery port for both reports and backups (reports previously had `AppPrivateDelivery` hard-coded). `compose` defaults stay the placeholders, so host tests are unchanged. Routes pass `camera` to the inbox and `documentImport` to the restore screen.

UI: the inbox has "Take a photo of a slip" next to "Add slip from photo"; the restore screen offers "Import a backup file" (the passphrase is entered first, then the file is chosen and streamed straight into staging, so nothing is held open; each check picks again); the same-install warning became "keep a copy elsewhere" (`backupKeepCopyElsewhere`), and "not available in this build" texts now say "isn't available on this phone". 5 keys revised and 7 added, EN and TH; Thai rows are in [thai-string-review.md](thai-string-review.md) (not reviewed, T025).

## Host tests (fakes for the plugin channels)

The adapters run unchanged over the plugins' default method-channel implementations, with `setMockMethodCallHandler` fakes on `plugins.flutter.io/image_picker`, `plugins.flutter.io/file_selector` and `dev.fluttercommunity.plus/share`. The Android (Pigeon) and iOS native sides are not exercised on the host.

| File | Tests | Covers |
|---|---|---|
| `test/data/image_source_adapter_test.dart` (new) | 10 | Gallery and camera arguments; type sniffing; allowlist, empty and missing files; 15 MiB boundary; cancel; every error code; missing plugin; lost-data cleanup; platforms without lost data. |
| `test/data/delivery_adapter_test.dart` (new) | 13 | Share path, MIME type and bytes at hand-off; deletion of the tmp file and plugin copy for delivered, dismissed, unavailable, error and missing plugin; refused names write nothing; stale file replaced; import streaming, deletion after read and after cancel, refusals, unreadable file → `ioFailure`; stager cap (cancelled source, staging removed, exact cap read in full); **cross-device restore**: a backup shared from install A is imported on a different install B, staged from the stream and restored, with equal tables except identity and no temporary file left. |
| `test/presentation/capture_test.dart` | +2 (EN, TH) | Camera button imports through the camera port only; both buttons with `UnavailableImageSource`. |
| `test/presentation/recovery_test.dart` | +2 (EN, TH) | "Import a backup file": picked after the passphrase, each import outcome message, wrong passphrase, restore completes; renamed keys. |
| `test/presentation/reports_test.dart` | +1 | `compose` wires the given delivery port to reports and exposes the given ports. |
| `test/release_scope_test.dart` | +2 | Transitive exemption self-check; plugin manifests. |

Test-first: both new adapter test files were run first and failed to compile (no adapter files). The presentation, release-scope and wiring tests were written before the UI, ARB and wiring changes but were not run in their failing state.

## Not verified (device evidence still owed)

- **Emulator/simulator runs** of picker, camera, share sheet and document picker, including permission denial and revocation (T011), cross-device restore and force-stop during import (T018), and network/log/manifest inspection on a running app (T024).
- **Whether share targets read the file before it is deleted.** The file and the Android plugin copy are deleted when the chooser returns. A target that reads the content URI later (for example a background upload) could fail; if so, keep the encrypted backup copy until the next launch and record that decision. CSV must still be deleted on return.
- The image_picker lost-data path, file_selector on a provider without a reported size, and HEIC handling of the iOS picker.
