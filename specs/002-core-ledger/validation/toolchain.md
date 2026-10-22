# Phase 1 toolchain decision record

**Recorded:** 2026-10-10  
**Task:** T001 (complete; T002 complete)  
**Scope:** `apps/mobile` only. Legacy `apps/frontend` and `apps/backend` were not used as Flutter validation evidence.

## Verified local inventory

| Item | Result | Evidence |
| --- | --- | --- |
| Flutter SDK / Dart SDK | Installed workspace-locally | Verified official arm64 Flutter `3.47.7` archive SHA-256 before extraction to `.tooling/flutter`; `.tooling/flutter/bin/flutter --version` reports Dart `3.13.5`. Neither SDK is installed globally. |
| Android command-line tools | Unavailable | `command -v adb` and a search for `adb`/`sdkmanager` produced no path. |
| Xcode | Present | `xcodebuild -version`: Xcode `27.0`, build `27A266a`. |
| Active Xcode developer directory | Present | `xcode-select -p`: `/Applications/Xcode.app/Contents/Developer`. |
| Java | Present, but version suitability unproved | `java -version`: OpenJDK `11.0.11`. Do not assume it satisfies the Android Gradle plugin selected by a future Flutter template. |
| iOS simulators | Unavailable | `xcrun simctl list devices available` failed because `CoreSimulatorService` was unavailable (`connection refused`). |
| Physical Android/iOS devices | Availability not verified in this session | No `adb` device tooling or physical-device identifier was available to this worker. |

The reference matrix remains pending: Pixel 6a / Android 14, iPhone 11 / iOS 17, Android API 24 and iOS 16 minimum checks (iOS 15 until the 2026-10-22 decision below), plus a current OS check on each platform. A simulator is not a substitute for ACC-09 or ACC-10 physical-device proof.

## Allowed dependency decision

The user's 2026-10-09 implementation request authorizes only the following plan-selected direct packages for this mobile increment. Their exact resolution must be recorded in `pubspec.lock` only after a Flutter SDK is installed and `flutter pub get` succeeds.

| Package | Candidate pin | Why it is in scope | Upstream compatibility / license status |
| --- | --- | --- | --- |
| Flutter / Dart | Flutter `3.47.7` / Dart `3.13.5` | Required SDK for the approved mobile shell | Official arm64 record: `stable/macos/flutter_macos_arm64_3.47.7-stable.zip`, released `2026-10-08T23:21:43.136712Z`, SHA-256 `dd9da574c3168460550117eb0e8dd0313ae934fabf64a82a6d557fff5fd1422e`. A fresh download verified this hash before extraction; `flutter --version` reports the selected SDK pair. |
| `drift` | `2.34.0` | Local database abstraction | Pub.dev changelog documents 2.34.0; its encryption direction requires `sqlite3` 3.x and SQLite3MultipleCiphers configuration. License audit remains pending lock resolution. |
| `sqlite3` | `3.7.0` | SQLite3MultipleCiphers native library source | Satisfies Drift `2.34.0`'s `^3.1.5` requirement; MIT. Final transitive resolution remains T002 evidence. |
| `flutter_secure_storage` | `11.2.0` | Platform-protected dataset key only | Pub.dev declares Dart SDK minimum 3.8 and BSD-3-Clause. Its Android minimum is API 23, compatible with API 24; iOS minimum is 12, compatible with iOS 15. `resetOnError` must not create a replacement dataset. |
| `path_provider` | `2.1.6` | Private application-support directory | Flutter `>=3.38` requirement is satisfied by Flutter `3.47.7`; BSD-3-Clause. Final transitive resolution remains T002 evidence. |
| `path` | `1.9.1` | Safe native path construction | Flutter `3.47.7`'s `flutter_localizations` source constrains `^1.9.1`; BSD-3-Clause. |
| `intl` | `0.20.3` | Flutter localization support | Flutter `3.47.7`'s `flutter_localizations` source constrains `^0.20.3`; BSD-3-Clause. It is not a finance-arithmetic dependency. |
| `drift_dev` | `2.34.0` | Drift generation | Must match the resolved Drift release. |
| `build_runner` | `2.14.1` | Authorized code generation | Compatible with Drift Dev `2.34.0`'s `analyzer >=10.0.0 <13.0.0`; do not use latest `2.16.2`, whose analyzer `>=14.3.0` constraint conflicts. MIT. |
| `flutter_lints` | `6.0.0` | Flutter analysis rules | SDK-compatible; BSD-3-Clause. |

No auth, networking, analytics, OCR, biometrics, Supabase, or SQLCipher package is authorized. No package has been installed.

## Native privacy decisions to validate after the shell builds

- Android minimum remains **API 24**. `flutter_secure_storage 11.2.0`'s shipped Android build configuration also requires `minSdk = 24`. Configure both legacy Auto Backup rules and Android 12+ data-extraction rules; do not rely on `allowBackup=false` as a complete transfer-control claim.
- iOS minimum was **15.0**; since 2026-10-22 it is **16.0** (see "iOS minimum raised to 16.0" below). The key is device-only and available only while unlocked; database close/cache clear on background or lock is an application responsibility. The iOS backup-exclusion API and installed-artifact behavior must be captured during T004.
- T003 may only use a random 32-byte key, a marker-first lifecycle, one background database owner, and a release-active cipher guard. An absent, wrong, locked, corrupt, or I/O-failing state must be unavailable/recovery, never an empty replacement dataset.

## Upstream sources checked

- Flutter release archive: <https://docs.flutter.dev/release/archive>
- Drift encryption and background database guidance: <https://drift.simonbinder.eu/platforms/encryption/> and <https://drift.simonbinder.eu/platforms/vm/>
- Package metadata: <https://pub.dev/packages/drift>, <https://pub.dev/packages/sqlite3>, <https://pub.dev/packages/flutter_secure_storage>, <https://pub.dev/packages/path_provider>, <https://pub.dev/packages/path>, and <https://pub.dev/packages/intl>
- Native backup/key references: <https://developer.android.com/identity/data/autobackup>, <https://developer.android.com/privacy-and-security/keystore>, and <https://developer.apple.com/documentation/security/restricting-keychain-item-accessibility>

## SDK integrity evidence

The sandboxed manifest request initially failed with `curl: (6) Could not resolve host: storage.googleapis.com`; a network-authorized request retrieved the official macOS manifest. This arm64 host selected Flutter `3.47.7` / Dart `3.13.5`, rather than the manifest's x64 current-release record.

The prior `/private/tmp/flutter_macos_arm64_3.47.7-stable.zip` was invalid and was not extracted or used. A single fresh, non-resumed download to `/private/tmp/flutter_macos_arm64_3.47.7-stable-verified-20261010.zip` completed with curl exit `0`. Its SHA-256 was `dd9da574c3168460550117eb0e8dd0313ae934fabf64a82a6d557fff5fd1422e`, exactly matching the official manifest. It was then extracted into the previously empty `.tooling/flutter`; Flutter analytics were disabled before SDK checks.

T001's pin and authorization record is now complete. T002 must still record `flutter doctor -v`, `flutter devices`, the resolved lockfile, and Android/iOS release-build outcomes. Resolve only the packages above; do not start T003 until both release builds and the Phase 1 gate requirements are satisfied.

## Task status

T001 is **complete**. T002 is **in progress**. T003--T005 and all downstream tasks are unstarted. No device, simulator, encryption, backup, or release-build claim is made by this record.

## T002 progress (2026-10-10)

| Check | Result |
| --- | --- |
| `flutter pub get` | Success. Authorized packages pinned exactly in `apps/mobile/pubspec.yaml`; `cupertino_icons` removed; `generate: true` enabled for gen-l10n. Lock resolved with no auth/network client packages (only transitive `http_parser`/`http_multi_server` from build tooling). |
| `flutter analyze` | No issues found. |
| `flutter build ios --release --no-codesign` | Success: `build/ios/iphoneos/Runner.app` (16.1 MB). Unsigned; not a device-install proof. |
| `flutter build apk --release` | Success: `build/app/outputs/flutter-apk/app-release.apk` (49.6 MB), minSdk 24 (`flutter.minSdkVersion`), built under JDK 24 (`JAVA_HOME` for the command only; global Java unchanged). Required user-accepted SDK licenses; `sdkmanager` then installed platform 36 and BuildTools 28.0.3, and Gradle auto-installed platform 35, BuildTools 36 and CMake 3.22.1. Signed with the template debug key; release signing is undecided. |
| `flutter doctor -v` other | iOS 27.0 simulator runtime not installed; CocoaPods reported not working (iOS build succeeded regardless). |
| `flutter devices` | Only macOS desktop and Chrome. No physical Android/iOS device. |

T002 closed: analyze and both release builds pass, iOS deployment target is 15.0 (raised to 16.0 on 2026-10-22), SDK and packages are pinned and locked. `gen-l10n`/`build_runner` have no inputs yet and belong to later tasks. Device/OS matrix evidence is still owed by T004/T005 (no physical devices connected).

## Decisions recorded 2026-10-10 (user)

- **Release signing:** keep debug signing for the prototype. No keystore, no distributable build; a release keystore must be supplied outside the repository before any distribution.
- **Test tooling:** `integration_test` (Flutter SDK package) is authorized as a dev-only dependency for T003 device tests, with its dev-only transitives (`flutter_driver`, `fuchsia_remote_debug_protocol`, `sync_http`, `webdriver`). `test_driver/integration_test.dart` supports profile-mode runs. `hooks.user_defines.sqlite3.source: sqlite3mc` selects SQLite3MultipleCiphers.

## Packages approved 2026-10-22 (user decision 3; 005 T028/T029)

The user approved exactly three runtime packages for 005 ([../../user-decisions-2026-10-22.md](../../user-decisions-2026-10-22.md), [../../005-capture-recovery/package-proposals.md](../../005-capture-recovery/package-proposals.md)). Each is pinned exactly in `apps/mobile/pubspec.yaml` and resolved by `flutter pub get` on 2026-10-22. Every version is the latest on pub.dev and compatible with Flutter `3.47.7` / Dart `3.13.5`.

| Package | Pin | Publisher | Licence | Purpose (port) |
| --- | --- | --- | --- | --- |
| `image_picker` | `1.2.4` | flutter.dev (verified) | BSD-3-Clause, plus an Apache-2.0 notice in the Android/iOS implementations | System photo picker and camera (`ImageSourcePort`) |
| `file_selector` | `1.1.0` | flutter.dev (verified) | BSD-3-Clause, plus an Apache-2.0 notice in `file_selector_android` | Choose a backup file to restore (`DocumentImportPort`) |
| `share_plus` | `13.3.1` | fluttercommunity.dev (verified) | BSD-3-Clause | System share sheet for backups and CSV (`ExportDeliveryPort`) |

Transitive runtime additions (26 lock entries, all BSD-3-Clause except `uuid`, MIT): the federated `image_picker_*` and `file_selector_*` implementations and platform interfaces, `share_plus_platform_interface`, `cross_file`, `flutter_plugin_android_lifecycle`, `mime`, `uuid`, `fixnum`, `http`/`http_parser` (declared by the two flutter.dev platform interfaces; imported only on the web, if at all) and `url_launcher_linux`/`_platform_interface`/`_web`/`_windows` (share_plus's desktop and web fallbacks). The release-scope test allows the `http` and `url_launcher_*` names only for those exact dependents. Details, the release APK manifest diff (no `INTERNET`, no new permission) and the adapter evidence: [../../005-capture-recovery/validation/packages.md](../../005-capture-recovery/validation/packages.md).

No other package was added at that point. `pdf`, `receive_sharing_intent` and `photo_manager` remain unapproved; for OCR see the next section.

## OCR spike package approved 2026-10-22 (product owner; 005 T027 spike)

The product owner approved an on-device OCR spike on 2026-10-22: `flutter_onnxruntime` plus bundled PaddleOCR PP-OCRv5 models behind the existing `OcrPort`. Pinned exactly in `apps/mobile/pubspec.yaml` and resolved by `flutter pub get` on 2026-10-22 (one lock entry; its Dart dependencies `path_provider`, `plugin_platform_interface`, `web` and `flutter_web_plugins` were already in the lock).

| Package | Pin | Publisher | Licence | Native runtime | Purpose (port) |
| --- | --- | --- | --- | --- | --- |
| `flutter_onnxruntime` | `1.9.0` (published 2026-10-06; lock sha256 `94565ad2a3f6f92b2e09c1b274c8e5f47f7c0cda0675c5484d5e16a2c4761123`) | masic.ai (verified) | MIT | ONNX Runtime `1.28.0` (MIT): Android `com.microsoft.onnxruntime:onnxruntime-android:1.28.0` (Maven Central); iOS through Swift Package Manager `masicai/onnxruntime-swift-package-manager` `1.28.0` (revision `3fb68950a5967c8c120f9f99a1a850a43985a4c9`, binary checksum `7e031979787f2da0f3ff45d18431db93c4443033020b210413b287a855870c3c`), a repackaging of Microsoft's `pod-archive-onnxruntime-c-1.28.0` | On-device text detection and recognition (`OcrPort`, adapter `PaddleOcr`) |

ONNX Runtime 1.29 and later turn usage telemetry on by default in the official Android and iOS builds; the plugin pins 1.28.0, and `test/release_scope_test.dart` fails if that pin changes. The bundled models (Apache-2.0, 12.7 MB), licence and network checks, size deltas and the release builds are in [../../005-capture-recovery/validation/ocr-spike.md](../../005-capture-recovery/validation/ocr-spike.md).

### iOS minimum raised to 16.0 (decision 2026-10-22)

ONNX Runtime's iOS package requires iOS 16, so the iOS deployment target moved from 15.0 to **16.0** (`ios/Runner.xcodeproj/project.pbxproj`, all three build configurations; the project uses Swift Package Manager and has no Podfile). This makes the open "iOS 15 minimum OS" gate moot: the minimum-OS check is now an iOS 16 run. Android is unchanged at **API 24**: the ONNX Runtime Android package declares `minSdkVersion 24` and the plugin `minSdk 21`.
