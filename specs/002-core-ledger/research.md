# Core-ledger technical research

**Retrieved:** 2026-10-04. **Status:** Proposed dependency choices; no packages installed or device behavior verified.

The current constitution, PRD v1.1 and feature specification control scope. Earlier cash-only planning has been superseded by the current user-managed investment ledger requirements. Asset classification and religious policy are not inferred from a ticker.

## Decisions and upstream evidence

| Decision | Allowed API or configuration and upstream location | Confidence / required proof |
|---|---|---|
| Drift with SQLite3MultipleCiphers for local persistence | [Drift encryption: Setup, Using, Important notice](https://drift.simonbinder.eu/platforms/encryption/): `hooks.user_defines.sqlite3.source: sqlite3mc`; `NativeDatabase.createInBackground(file, setup: ...)`; inspect `PRAGMA cipher` and set `PRAGMA key` before database access. | High confidence in supported direction; prove cipher presence and unreadability with absent/wrong key in release builds. Runtime failure handling must replace a debug-only assertion. |
| Background database execution | [Native Drift: Getting started](https://drift.simonbinder.eu/platforms/vm/): `NativeDatabase.createInBackground`. | Keep one database owner and serialize writes. Measure projection work separately; an asynchronous method alone does not move CPU work off the UI isolate. |
| Platform-protected key | [flutter_secure_storage configuration](https://pub.dev/packages/flutter_secure_storage), [accessibility enum](https://pub.dev/documentation/flutter_secure_storage/latest/flutter_secure_storage/KeychainAccessibility.html): `FlutterSecureStorage.read/write/delete`; iOS `IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device)`. | Verify exact pinned-version behavior, entitlement setup and absence/locked/error distinctions. Android defaults use RSA-OAEP wrapping and AES-GCM storage. |
| Foreground-only key access | [Apple keychain accessibility](https://developer.apple.com/documentation/security/restricting-keychain-item-accessibility). Device-only, unlocked access fits foreground ledger use. | A lock-screen transition requires closing the open DB and clearing application caches; keychain restrictions alone do not lock an already open database. No background ledger processing in this feature. |
| No hardware-security claim | [Android Keystore](https://developer.android.com/privacy-and-security/keystore). Hardware backing depends on the device. | Do not advertise universal hardware-backed encryption. Record actual test-device support where checked. |
| Exclude OS backup and transfer | [Android Auto Backup: control backup / include and exclude files](https://developer.android.com/identity/data/autobackup). Configure legacy `fullBackupContent` and Android 12+ `data-extraction-rules` as well as manifest settings. | `allowBackup=false` alone is insufficient for some device transfers. Test cloud backup and device-to-device paths, including key preferences and DB sidecars. iOS exclusion implementation and restore tests remain a Phase 1 gate. |
| Minimal Flutter architecture | [Flutter architecture guide](https://docs.flutter.dev/app-architecture/guide), [ChangeNotifier](https://api.flutter.dev/flutter/foundation/ChangeNotifier-class.html), [Navigator](https://api.flutter.dev/flutter/widgets/Navigator-class.html). Views, view models, repositories, services; SDK notifications and navigation suffice initially. | Explicit constructor injection; no state-management or routing dependency required for this slice. Keep ledger invariants in pure Dart. |
| Thai and English localization | [Flutter internationalization: generating localizations](https://docs.flutter.dev/ui/internationalization). ARB files, generated localizations, `flutter_localizations`, `intl`. | Verify Buddhist-era input conversion and currency precision independently; formatting is not financial arithmetic. |
| Native mobile baseline | [Flutter supported platforms](https://docs.flutter.dev/reference/supported-platforms). Proposed minimum Android API 24 and iOS 15. | Pin exact Flutter/Dart versions and resolve compatible package/platform minimums in Phase 1; raise a conflict explicitly rather than silently dropping supported devices. |
| Layered tests | [Flutter testing overview](https://docs.flutter.dev/testing/overview), [integration testing](https://docs.flutter.dev/testing/integration-tests). Unit, widget and device integration tests. | Native crash, backup/transfer and release-build checks require platform/device procedures beyond widget tests. |

### Encryption alternative

SQLite3MultipleCiphers is not SQLCipher. There is no legacy encrypted mobile database in this repository and no SQLCipher interoperability requirement. Drift's current guide supersedes its earlier `sqlcipher_flutter_libs` route for new apps. Do not install both engines or assume a plaintext SQLite library supplies encryption.

If interoperability becomes necessary, reassess the [SQLCipher fallback](https://pub.dev/packages/sqflite_sqlcipher) and Drift's adapter guidance. That route has Android release shrinking and iOS native dependency considerations. This is a contingency, not an additional dependency in the proposed stack.

### Dependency boundary

Proposed direct runtime dependencies: `drift`, `sqlite3`, `flutter_secure_storage`, `path_provider` for the private application-support directory, `path` for path handling, and localization dependencies. Development dependencies: `drift_dev`, `build_runner`, Flutter SDK test packages and Flutter lint rules. Verify directory behavior through the [path_provider example/API](https://pub.dev/packages/path_provider) before wiring storage. Exact versions and transitive licenses must be recorded in the spike and lockfile.

No dependency is installed by this plan. Selection does not waive the repository's dependency-change rule. Do not add Supabase, HTTP, OCR, biometrics, analytics or financial APIs to this feature. The accepted Supabase role remains public reference data in a later increment.

An optional OS-authenticated app lock would use [local_auth](https://github.com/flutter/packages/blob/main/packages/local_auth/local_auth/README.md) and OS credentials, not a custom PIN. Its `authenticate()` supports credential fallback unless `biometricOnly` is selected. A separate lock requirement and device tests are needed before adding it; the baseline still obscures app-switcher snapshots and closes sensitive resources on backgrounding.

## Repository evidence and unresolved feasibility

- No Flutter project or Flutter/Dart executable was available in the inspected workspace/PATH. Existing `apps/frontend` and `apps/backend` are retained legacy code, not implementation evidence for this plan.
- The spec requires absolute valuations with coverage, explicit selection history and atomic DCA transfers. A single mutable account balance cannot preserve those semantics; see [data model](data-model.md).
- No universal ordering of date-only entries can be inferred. Uncertain coverage must remain reviewable rather than acquiring fabricated timestamps.
- Platform encryption, interrupted deletion, backup exclusions, key lifecycle and performance remain unproved. Phase 1 must stop implementation progression if the storage candidate fails; never silently fall back to plaintext.
- Production religious conclusions remain gated by a qualified, versioned policy. This feature performs bookkeeping only and does not compute Nisab, Hawl or Zakat.
