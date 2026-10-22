# Package proposals: Capture and recovery

**Date:** 2026-10-17 | **Feature:** 005-capture-recovery  
**Status:** User decision 2026-10-22: `image_picker`, `file_selector` and `share_plus` are **APPROVED** and, since 2026-10-22, **INSTALLED** (`image_picker 1.2.4`, `file_selector 1.1.0`, `share_plus 13.3.1`) after the checks below: licences recorded, strictly on-device, and no `INTERNET` or other new permission in the release APK's merged manifest ([validation/packages.md](validation/packages.md)). `pdf` and every other entry stay **PROPOSED**. OCR: the user suggested a CPU-based engine, **IndraOCR**, instead of the entries below; its existence, licence, Thai support, on-device operation and Flutter/mobile support are unverified and must be researched before it is proposed.

The constitution forbids new dependencies without explicit authorization. This feature therefore ships ports with manual, unavailable and fake adapters (see [plan.md](plan.md)). This document lists the packages that would supply the blocked capabilities so the user can decide.

Facts marked **verify** come from memory and were not re-checked against pub.dev or upstream during drafting. Re-check every field before approval: version, licence, publisher, platform minimums, merged manifest, network behaviour. Record the resolved pin in `specs/002-core-ledger/validation/toolchain.md`.

## Non-negotiable acceptance rules for any approved package

1. **On-device processing only.** No cloud fallback and no remote model inference. For any model download, telemetry or analytics path, the package must either be disabled with evidence or the package is rejected.
2. **No `INTERNET` permission.** The merged Android manifest (`build/app/intermediates/merged_manifests/.../AndroidManifest.xml`) must still contain no `android.permission.INTERNET`. If a library merges it in, remove it with `tools:node="remove"`, then show the feature still works and opens no socket. Otherwise reject the package.
3. **No broad permissions by default.** Prefer the system photo picker and the document picker. Adding `READ_MEDIA_IMAGES`, `READ_EXTERNAL_STORAGE` or iOS full photo access needs its own recorded decision (D-08).
4. **Licence compatibility.** The licence must be compatible with distribution, and its notices must be included.
5. **No plaintext residue.** Temporary files created by the package (picker copies, share `FileProvider` files) are deleted after hand-off and live under `izakat_dataset/` where possible.
6. **Pinned versions and native evidence.** Pin an exact version and lock it. Add an adapter contract test (T004 contract), plus emulator evidence before the task is checked.

## Proposals

| # | Package | Purpose (port) | Licence | Strictly on-device? | Network behaviour | Platform / OS support | Android manifest impact (no-INTERNET) | Decision |
|---|---|---|---|---|---|---|---|---|
| 1 | `flutter_tesseract_ocr` **(verify name, publisher, maintenance)** | Tesseract OCR with Thai + English traineddata (`OcrPort`). PRD FR-07 names Tesseract as the initial evaluation candidate. | Package licence **verify**. Tesseract engine and `tessdata` files are Apache-2.0. | Yes, when `tha`/`eng` traineddata are bundled as assets (no runtime download). | None expected if traineddata is bundled. Confirm the package never fetches data at runtime **(verify)**. | Android and iOS via native Tesseract wrappers **(verify minimum OS and maintenance)**. Adds several MB per language model. | Expected none **(verify merged manifest)**. | PROPOSED — awaiting user approval |
| 2 | `google_mlkit_text_recognition` (publisher flutter-ml.dev **verify**) | ML Kit on-device text recognition (`OcrPort`) | MIT (plugin) **verify**; ML Kit SDK under Google's ML Kit terms | Recognition runs on-device with the bundled model. **ML Kit text recognition v2 does not support Thai script** (supported: Latin, Chinese, Devanagari, Japanese, Korean). Thai month names and labels would not be read; digits would be. | ML Kit may send usage/diagnostic data to Google, and Google Play services may download unbundled models **(verify current terms and whether it can be disabled)**. | Android, plus iOS through CocoaPods. iOS minimum per current GoogleMLKit pods **verify**. | Likely merges `INTERNET`/`ACCESS_NETWORK_STATE` from ML Kit common **(verify)**. These would need `tools:node="remove"` and proof that no socket opens. | PROPOSED — awaiting user approval (weak fit: no Thai script, telemetry risk) |
| 3 | `image_picker` (flutter.dev) | Pick an image from the gallery or camera (`ImageSourcePort`) | BSD-3-Clause | Yes | None | Android uses the system photo picker where available **(verify default behaviour and backport range)**. iOS uses `PHPickerViewController`, which needs no photo-library permission for picking. Camera needs `NSCameraUsageDescription`. | None expected; no storage permission needed with the photo picker **(verify merged manifest)**. | **INSTALLED `1.2.4`** (approved 2026-10-22). Verified: publisher flutter.dev; BSD-3-Clause plus an Apache-2.0 notice; Android photo picker and iOS PHPicker need no permission; camera through the camera app, no `CAMERA` permission declared; merged manifest adds a non-exported FileProvider and a disabled Play-services photo-picker marker service, no permission ([validation/packages.md](validation/packages.md)). |
| 4 | `file_selector` (flutter.dev) | Choose a backup file to restore (`DocumentImportPort`) | BSD-3-Clause | Yes | None by the package. A cloud-provider document picked by the user may be fetched by that provider's app, outside iZakat. | Android (Storage Access Framework) and iOS (document picker) for opening files. Saving to a user-chosen location is limited or unsupported on mobile **(verify)**, so it is not proposed for export. | None expected **(verify)**. | **INSTALLED `1.1.0`** (approved 2026-10-22). Verified: publisher flutter.dev; BSD-3-Clause plus an Apache-2.0 notice; adds nothing to the merged manifest; saving to a chosen location is unsupported on mobile, so export uses `share_plus`. The Android plugin reads the whole file into memory and copies it to the cache, which the adapter deletes ([validation/packages.md](validation/packages.md)). |
| 5 | `share_plus` (fluttercommunity.dev) | Hand a verified backup container or an in-memory CSV to the system share sheet (`ExportDeliveryPort`) | BSD-3-Clause | Yes (the package itself) | None by the package. The user-chosen target may upload, which the PRD permits for user-selected exports. | Android (`ACTION_SEND` via `FileProvider`), iOS (`UIActivityViewController`) | Adds a `FileProvider` declaration **(verify)**, no `INTERNET` expected. Requires a file on disk: use `outbox/tmp/` and delete after return. | **INSTALLED `13.3.1`** (approved 2026-10-22). Verified: publisher fluttercommunity.dev; BSD-3-Clause; adds a non-exported FileProvider (`cache/share_plus/`) and a non-exported chooser receiver, no permission. Transitive `url_launcher_*` (Linux/Windows/web fallbacks only) and `uuid`. The Android plugin copies each file to `cache/share_plus/`; the adapter deletes that copy and its own `outbox/tmp/` file on return ([validation/packages.md](validation/packages.md)). |
| 6 | `receive_sharing_intent` **(verify name, publisher, licence, maintenance)** | Accept images shared into iZakat (share-intake port, PRD FR-07 item 1) | **verify** | Yes | None expected **(verify)** | Android intent filters (`ACTION_SEND` `image/*`). iOS needs a Share Extension target and an App Group **(verify)**. | Adds intent filters to `MainActivity`. No `INTERNET` expected **(verify)**. | PROPOSED — awaiting user approval |
| 7 | `photo_manager` (fluttercandies) **(verify)** | Optional discovery of new slip images at app open (discovery port) | Apache-2.0 **verify** | Yes | None expected. Photos in iCloud Photos may be downloaded by the OS on access **(verify `isNetworkAccessAllowed` handling)**. | Android and iOS with limited-library support **(verify)** | Requires `READ_MEDIA_IMAGES` (Android 13+), which Google Play restricts to apps with core photo use **(verify current policy)**. iOS needs `NSPhotoLibraryUsageDescription`. | PROPOSED — awaiting user approval (deferred by D-08; off by default if approved) |
| 8 | `pdf` (DavBfr) | Render PDF reports in memory (`PdfRendererPort`) | Apache-2.0 **verify** | Yes (pure Dart) | None | All platforms (pure Dart) | None | PROPOSED — awaiting user approval. Thai shaping and mark placement with an embedded Thai font (e.g. Noto Sans Thai, OFL) must be verified (D-09). |
| 9 | `crypto` (dart.dev) | SHA-256 for fingerprints and the container digest (replaces in-repo `core/crypto/sha256.dart`) | BSD-3-Clause | Yes (pure Dart) | None | All platforms | None. Already a *transitive* dependency (`crypto 3.0.7` in `pubspec.lock`), but declaring it as a direct dependency is still a dependency change. | PROPOSED — awaiting user approval (optional; in-repo implementation planned by default, D-11) |

## Alternatives that need no package

These are recorded so the user can choose between adding packages and writing small in-repo platform channels. The app already writes in-repo channels for backup exclusion (`AppDelegate.swift`, `com.izakat.mobile/backup_exclusion`):

- **Image picking.** Android `ACTION_PICK_IMAGES` / `ACTION_OPEN_DOCUMENT` (`image/*`) with no storage permission; iOS `PHPickerViewController`.
- **Restore import and backup save.** Android Storage Access Framework (`ACTION_OPEN_DOCUMENT`, `ACTION_CREATE_DOCUMENT`); iOS `UIDocumentPickerViewController` for import and export.
- **On-device OCR.** iOS Vision `VNRecognizeTextRequest`; Thai language support depends on the iOS version **(verify)**. Android has no built-in OCR API without ML Kit or Tesseract, so this does not solve Android.

In-repo channels avoid third-party code and manifest merges. In exchange they add native code to maintain and test on both platforms. Either route must satisfy the acceptance rules above.

## Rejected or not needed

- **Cloud OCR services:** prohibited by PRD FR-07 and §6.
- **General cryptography packages** (e.g. `cryptography`, `pointycastle`): not needed. The bundled SQLite3MultipleCiphers provides authenticated encryption and the KDF ([plan.md](plan.md#backup-cryptography-feasibility)). Reconsider only if T001 fails.
- **`archive` / ZIP:** not needed. Each CSV report is a single self-describing file.
- **Unicode normalisation packages:** avoided by the passphrase character policy (D-06).

## Decision log

| Date | Package | Decision | By |
|---|---|---|---|
| 2026-10-17 | all above | Proposed only; none approved or installed | — |
| 2026-10-22 | `image_picker`, `file_selector`, `share_plus` | Approved for installation; `pdf` and the rest stay proposed | User ([../user-decisions-2026-10-22.md](../user-decisions-2026-10-22.md)) |
| 2026-10-22 | `image_picker 1.2.4`, `file_selector 1.1.0`, `share_plus 13.3.1` | Installed after licence, on-device and merged-manifest checks; pins in `specs/002-core-ledger/validation/toolchain.md` | 005 T028/T029 |
