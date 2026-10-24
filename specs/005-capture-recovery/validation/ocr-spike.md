# On-device OCR spike: PaddleOCR PP-OCRv5 behind `OcrPort` (T027 spike)

**Date:** 2026-10-22 | **Task:** T027 (spike; **stays unchecked**) | **Evidence level:** host tests, a host Python reference run of the real models on **synthetic** slips, release APK and iOS builds. No emulator, simulator or device ran the OCR, and no real slip was used.

**Authority:** product-owner decision of 2026-10-22 approving an on-device Thai + English slip-OCR spike with `flutter_onnxruntime` and the bundled PaddleOCR PP-OCRv5 Thai models, and raising the iOS minimum to 16.0. T027 stays unchecked: the supported-slip matrix needs the real-slip evaluation on the user's device (below), a consented corpus (D-02) and templates.

## Packages and models

### `flutter_onnxruntime` (checked on 2026-10-22)

Checked through the pub.dev API (`/api/packages/flutter_onnxruntime`, `/publisher`, `/score`) and by reading the 1.9.0 archive. The archive was identical to the pub cache copy that `flutter pub get` resolved.

| Field | Value |
|---|---|
| Pin | `1.9.0` (latest; published 2026-10-06). Lock sha256 `94565ad2a3f6f92b2e09c1b274c8e5f47f7c0cda0675c5484d5e16a2c4761123` |
| Publisher | `masic.ai` (verified publisher); 150/160 pub points |
| Licence | MIT ("Copyright (c) 2025 MASIC AI") |
| SDK | Dart `^3.7.0`, Flutter `>=3.3.0` (satisfied by 3.47.7 / 3.13.5) |
| Dart dependencies | `path_provider`, `plugin_platform_interface`, `web`, `flutter_web_plugins`. All were already in the lock, so `pubspec.lock` gained a single entry |
| Android | Plugin `minSdk 21`. It pulls `com.microsoft.onnxruntime:onnxruntime-android:1.28.0` (Maven Central, MIT), whose AAR manifest declares only `minSdkVersion 24`, with no permission or component. The app stays at **API 24**, so no change was needed |
| iOS | Requires **iOS 16.0** (podspec and `Package.swift`). The app builds with Swift Package Manager, which fetches `https://github.com/masicai/onnxruntime-swift-package-manager` `1.28.0` (revision `3fb68950a5967c8c120f9f99a1a850a43985a4c9`). Its binary target `onnxruntime-libs-1.28.0.zip` has SwiftPM checksum `7e031979787f2da0f3ff45d18431db93c4443033020b210413b287a855870c3c`. It is masic.ai's library-format repackaging of Microsoft's `pod-archive-onnxruntime-c-1.28.0`, fetched at build time only. With CocoaPods the plugin would use `onnxruntime-objc 1.28.0` instead. `Package.resolved` is committed |
| Privacy manifest | The plugin's `PrivacyInfo.xcprivacy` declares no tracking, no tracking domains, no collected data and no required-reason APIs |
| Build warning | Flutter warns that the plugin applies the Kotlin Gradle Plugin and that "future versions of Flutter will fail to build" such plugins (risk below) |

**Network behaviour.**
- The plugin's Kotlin and Swift sources contain no network API (`HttpURLConnection`, `java.net`, `URLSession`, telemetry).
- The ONNX Runtime 1.28.0 libraries import no network symbols. `llvm-nm -D --undefined-only` on the arm64 Android `libonnxruntime.so` and `libonnxruntime4j_jni.so` (from both the AAR and the built APK) finds no `socket`, `connect`, `getaddrinfo`, `gethostbyname`, `send`, `recv` or `curl_easy_init`. `nm -u` on the iOS static library `libonnxruntime-ios.a` and on the built `Runner` binary finds none either.
- The libraries contain no telemetry endpoint string (`events.data.microsoft`).
- The AAR has no `TelemetryInitializer` provider.

**ONNX Runtime 1.29 and later turn 1DS usage telemetry on by default in the official Android and iOS builds**, reporting to `mobile.events.data.microsoft.com` ([v1.29.0 release notes](https://github.com/microsoft/onnxruntime/releases/tag/v1.29.0)). The plugin pins 1.28.0, and its podspec says it stays below 1.29 for this reason. `test/release_scope_test.dart` now fails if the resolved plugin's Android, podspec or SPM pin is anything but `1.28.0`. Any upgrade needs a new review: set `ORT_DISABLE_TELEMETRY=1` before ONNX Runtime initialises, or use a build without telemetry.

The plugin's Linux and Windows builds download ONNX Runtime at build time. iZakat targets neither.

### Models (official ONNX exports; no conversion was needed)

PaddlePaddle publishes official ONNX exports on Hugging Face. The ONNX graphs carry `p2o.*` initializer names, so they were produced with paddle2onnx by PaddlePaddle, not by this project. Each file was downloaded at a pinned commit, and its SHA-256 equals the Hugging Face LFS digest.

| Asset (`apps/mobile/assets/ocr/`) | Source (repository @ commit, file) | Licence | Bytes | SHA-256 |
|---|---|---|---|---|
| `pp_ocrv5_mobile_det.onnx` | [`PaddlePaddle/PP-OCRv5_mobile_det_onnx`](https://huggingface.co/PaddlePaddle/PP-OCRv5_mobile_det_onnx) @ `e6f4fa85f00e168c862bc462aebca69eef9b3d3d`, `inference.onnx` | Apache-2.0 (model card) | 4,826,518 | `a431985659dc921974177a95adcfbb90fd9e51989a5e04d70d0b75f597b6e61d` |
| `th_pp_ocrv5_mobile_rec.onnx` | [`PaddlePaddle/th_PP-OCRv5_mobile_rec_onnx`](https://huggingface.co/PaddlePaddle/th_PP-OCRv5_mobile_rec_onnx) @ `1d4adbbafb1034a2fd6618498575b81ea7b69f69`, `inference.onnx` | Apache-2.0 (model card) | 7,891,015 | `27618be66018f8598ac0a526a593f9f1cebf794e7eded93428e8fb016e537f5f` |
| `th_pp_ocrv5_dict.txt` | `PostProcess.character_dict` of the same repository's `inference.yml` (SHA-256 `f6ba7fefc38ca1ff398ddafa75d67d16e0b3757c4e6c833adffee98a981766c9`), one character per line | Apache-2.0 | 1,767 | `57f5406f94bb6688fb7077f7be65f08bbd71cecf48c01ea26c522cb5c4836b7a` |
| **Total** | | | **12,719,300** (12.1 MiB) | |

- **Source models:** the Paddle-format originals are [`PaddlePaddle/th_PP-OCRv5_mobile_rec`](https://huggingface.co/PaddlePaddle/th_PP-OCRv5_mobile_rec) @ `9e25080455925d3943f5db885fddc79db6a07ca3` and [`PaddlePaddle/PP-OCRv5_mobile_det`](https://huggingface.co/PaddlePaddle/PP-OCRv5_mobile_det) @ `0d63e78e2b680928f6b1747d76a08db6e645efb7`, both Apache-2.0.
- **Dictionary:** 524 entries: 83 Thai characters (all but ฃ, ๎, ๏ and ๛), the Thai digits ๐–๙, ASCII letters, digits and punctuation, and `฿`.
- **Recognition output:** 526 classes: CTC blank (0), the 524 entries and a final space class (PaddleOCR `use_space_char`).
- **Shapes:** detection input `x` is `[N, 3, H, W]` and its output a `[N, 1, H, W]` probability map. Recognition input `x` is `[N, 3, 48, W]` and its output `[N, W/8, 526]`, already softmaxed.
- **Bundling:** the models are bundled as Flutter assets (`flutter: assets: - assets/ocr/`) and never downloaded at run time. `test/data/paddle_ocr_pipeline_test.dart` pins the three digests and the exact file set.

Commands (2026-10-22, throwaway directories under `/tmp/ocrspike`; each download went into its own empty directory):

```sh
curl -sL -o rec/inference.onnx https://huggingface.co/PaddlePaddle/th_PP-OCRv5_mobile_rec_onnx/resolve/1d4adbbafb1034a2fd6618498575b81ea7b69f69/inference.onnx
curl -sL -o rec/inference.yml  https://huggingface.co/PaddlePaddle/th_PP-OCRv5_mobile_rec_onnx/resolve/1d4adbbafb1034a2fd6618498575b81ea7b69f69/inference.yml
curl -sL -o det/inference.onnx https://huggingface.co/PaddlePaddle/PP-OCRv5_mobile_det_onnx/resolve/e6f4fa85f00e168c862bc462aebca69eef9b3d3d/inference.onnx
shasum -a 256 rec/* det/*
python3 -m venv venv && ./venv/bin/pip install onnxruntime==1.28.0 numpy pillow pyyaml
# Python 3.14.6; resolved onnxruntime 1.28.0, numpy 2.5.4, Pillow 13.0.0, PyYAML 6.0.3
./venv/bin/python -I extract_dict.py rec/inference.yml th_dict.txt
# extract_dict.py: yaml.safe_load(...)['PostProcess']['character_dict'], assert every entry is one
# character, write '\n'.join(entries) + '\n' (UTF-8, LF)
```

## Licence notices (open before any distributable build)

- **Already listed:** the plugin's MIT licence appears in Flutter's `NOTICES`.
- **Not yet listed:** ONNX Runtime (MIT, plus its third-party notices) is linked natively from Maven and SPM, and the models are Apache-2.0 assets. Flutter does not collect either automatically. The prototype is not distributed (debug-signed APK, unsigned iOS).
- **Before distribution:** add the ONNX Runtime licence and `ThirdPartyNotices`, and the Apache-2.0 licence for the models, to the app's licence page, for example through `LicenseRegistry`.
- **Done 2026-10-24 (registry only):** both are now registered through `LicenseRegistry`, with the thai-slip-ocr notice, by `registerThirdPartyNotices()` at startup. Details are in "Generic label-based template" below. The app still has no licence-page entry point.

## Minimum OS changes

- **iOS: 15.0 → 16.0**, by decision 2026-10-22.
  - Applied to `IPHONEOS_DEPLOYMENT_TARGET` in `ios/Runner.xcodeproj/project.pbxproj` (Debug, Release and Profile). The project uses Swift Package Manager and has no Podfile.
  - The built `Info.plist` has `MinimumOSVersion 16.0`.
  - This makes the 002 "iOS 15 minimum OS" gate moot; the minimum-OS check is now an iOS 16 run.
  - Updated: 002 `validation/toolchain.md`, `plan.md`, `validation/device-runbook.md` and `validation/README.md`; `specs/README.md`; `apps/mobile/README.md`; and [packages.md](packages.md).
  - **Not updated:** `CLAUDE.md` still lists "iOS 15" among the open 002 gates; it is outside this change's scope.
- **Android: unchanged at API 24.** The runtime's requirement (24) equals the current minimum.

## Implementation

| File | Role |
|---|---|
| `lib/features/capture/adapters/paddle_ocr_pipeline.dart` | Pure Dart (no Flutter, IO or logging): decode-independent image ops, DB post-processing, crops, CTC decoding and reading order. |
| `lib/features/capture/adapters/paddle_ocr.dart` | `PaddleOcr implements OcrPort`, the `OcrInference` interface and `decodeOcrImage` (`dart:ui`). |
| `lib/features/capture/adapters/onnx_ocr_inference.dart` | `loadBundledPaddleModels()`: `flutter_onnxruntime` sessions from the assets with `providers: [CPU]`, plus the dictionary. |
| `lib/app/dependencies.dart` | `compose(ocr:)` (default `ManualEntryOcr`); `production()` passes `PaddleOcr.bundled()`. |

**Pipeline.** It mirrors PaddleOCR's configuration for these models (`inference.yml`):

1. **Decode** with the platform codecs to straight RGBA, with the longest side ≤ 2048 (`ImageDescriptor`, `targetWidth`/`targetHeight`). Undecodable bytes → `OcrNotRecognized(unsupportedImage)`.
2. **Detection input.** Scale the longest side to ≤ 960 (never up) and round each side half-up to a multiple of 32. While the image is at least twice the target, halve it with a 2×2 box average to avoid aliasing; then resample bilinearly with pixel centres mapped to pixel centres. Channels are BGR, normalised as `(v/255 − mean)/std` with ImageNet mean and std.
3. **DB post-processing.** Mark pixels with probability > 0.3 and group them into 8-connected regions (at most 1000). Keep regions with a mean probability ≥ 0.6. Take each region's minimum-area rectangle of the pixel squares (convex hull and rotating edges), with the angle normalised to (−45°, 45°]. Drop sides < 3, unclip each side by `area × 1.5 / perimeter`, then drop sides < 5. Corners are mapped back to image pixels.
4. **Crop and recognition input.** Each line is sampled straight from the decoded image into 48 px height and `ceil(48·w/h)` width (≤ 3200), BGR, `(v/255 − 0.5)/0.5`, zero-padded to ≥ 320. Boxes at least 1.5× taller than wide are turned a quarter counter-clockwise, as PaddleOCR's `rot90` does.
5. **Recognition.** One inference per line.
6. **CTC greedy decoding** with the dictionary, space class last. The confidence is the mean peak of the emitted characters. Lines with confidence < 0.5 or empty text are dropped.
7. **Reading order.** Centres are de-skewed by the median angle of the long boxes. Rows are top to bottom: a box within half a text height of a row's first box joins it. Each row is joined left to right with one space, so a slip's label and value become one line.

Thai digits are left as recognised; the existing slip parser normalises them.

**Off the UI isolate.** Steps 2–4 and 6–7 run in `Isolate.run`, each closure built in a synchronous top-level function so it captures only plain data. The UI isolate only decodes asynchronously through the engine and awaits plugin messages; inference runs natively. The plugin runs inference on the platform main thread (risk below).

**Port contract.**
- **Success:** `OcrRecognized(OcrText(lines), engineId: 'paddleocr-ppocrv5-mobile-th', engineVersion: 'det-e6f4fa8+rec-1d4adbb+ort-1.28.0+pipeline-1')`; `info.onDevice` is true.
- **No positions or confidences in the port:** `OcrText` carries text lines only, so box positions and confidences stay inside the adapter (`RecognizedLine`). The port was not widened.
- **Errors:** inference errors or malformed outputs → `OcrNotRecognized(failed)`. An image with no text → recognised with no lines.
- **Fallback:** models load on first use, not at app start. If they do not load (missing asset, session error) the port returns exactly `ManualEntryOcr`'s result (`unavailable`, every field "not read") and does not retry during that run.
- **Privacy:** recognised text is never printed or logged; `toString` of every new type omits it.

**Fields** come only from a registered template. Until 2026-10-24 the production registry was empty (D-02), so every slip stayed "unsupported" with manual fields. Since then the generic label-based template can read fields, and the user confirms each one (below).

## Host tests (test-first)

`test/data/paddle_ocr_pipeline_test.dart` was written first and failed to compile with no implementation. `test/data/paddle_ocr_adapter_test.dart` likewise. All other files were run only after the code existed.

| File | Tests | Covers |
|---|---|---|
| `test/data/paddle_ocr_pipeline_test.dart` (new) | 28 | Asset digests and exact file set; dictionary (524 single characters, Thai digits, parse errors); detection size rounding; BGR mean/std normalisation; bilinear pixel-centre maths; box halving; buffer validation; DB post-processing on synthetic probability maps (upright, tall, 20° rotated, low-score/tiny/below-threshold dropped, 8-connectivity, bad size); recognition crop size, padding, BGR, quarter turn, width cap; CTC decoding of synthetic logits with the Thai dictionary (`จำนวนเงิน ๑,๒๕๐.๐๐ บาท`, repeats, blanks, space class, confidence, size errors); line ordering (rows, label + value, 3° skew, confidence drop, `toString`). The skew test was added after the synthetic run below showed rotated label/value rows splitting; it was not run before the fix. |
| `test/data/paddle_ocr_adapter_test.dart` (new) | 12 | `PaddleOcr` over a fake inference: on-device identity; reading order; no text in `toString`; detection and recognition shapes; SYNTHETIC-A extraction reads the amount while the production registry reads nothing; empty image; fallback to manual entry with a single load attempt; undecodable image → `unsupportedImage`; inference error or malformed output → `failed`. `decodeOcrImage` (`dart:ui`): RGBA, downscaling to 2048, non-image bytes. The binding over fake `flutter_onnxruntime` and `path_provider` channels: both assets loaded, CPU provider only, dictionary; tensor shapes, `Float32List` transfer, every native value released; a session error leaves the port on manual entry. |
| `test/data/ocr_eval_candidates_test.dart` (new) | 3 | The evaluation kit's template-free candidates on the synthetic text fixtures. |
| `test/presentation/reports_test.dart` | +1 | `compose(ocr:)` wires the given port into the capture inbox. |
| `test/release_scope_test.dart` | +1, and 3 updated | `flutter_onnxruntime` added to the authorised direct set; its Android plugin manifest is checked with the others; a new test pins ONNX Runtime 1.28.0 in the plugin's Gradle, podspec and `Package.swift`; `AZURE` (the remote execution provider) is banned in `lib/` next to the existing socket, HTTP and analytics bans, which are unchanged. |

ONNX Runtime cannot run in the host test VM, so the adapter tests use a fake inference and fake plugin channels.

**Final run (2026-10-22).** The full host suite passes 1720/1720 (1675 before the change, plus 45). `flutter analyze` reports no issues. `dart format` changes no hand-written file; it would reformat only the generated `ledger_database.g.dart`, which was already so before this change and was left untouched.

**Parity with the Python reference.** A temporary test, deleted afterwards and not committed, loaded the intermediates the Python reference dumped for one degraded synthetic slip (2222×2046, rotated, blurred, JPEG). The Dart pipeline matched it:

| Stage | Result |
|---|---|
| Detection input | Maximum absolute difference 4.7e-10 |
| Boxes | 14/14 with the same corners (maximum difference 4.5e-13 px) |
| Recognition inputs | Identical |
| CTC texts | 14/14 equal |
| Ordered lines | Equal |

## Synthetic end-to-end evaluation of the real models (host, Python; **synthetic, not slip-matrix evidence**)

**Method.**
- **Setup:** the throwaway venv above, with `ORT_DISABLE_TELEMETRY=1` set as well (1.28.0 has no telemetry uploader) and the CPU provider. The reference pipeline mirrors the Dart one (parity above).
- **Slips:** 80 invented slips, rendered with Pillow in the macOS fonts Thonburi (regular and bold), Sukhumvit Set and Ayuthaya.
  - Layouts: SYNTHETIC-A (Thai labels, `จำนวนเงิน … บาท`, Thai-month date, `เลขที่รายการ: SYN…`, a balance line) and SYNTHETIC-B (`Date: dd/mm/25yy`, `Amount: THB …`, `Ref: SYN…`).
  - Sizes: 1080 or 2160 px wide.
  - Values: random amounts, dates and references (seed 20261022).
- **Clean set:** 40 slips. **Degraded set:** 40 slips with ±2° rotation, Gaussian blur and JPEG quality 70.
- **Scoring:** exact match of the field text captured by the SYNTHETIC-A/B template rules over the OCR lines.

| Set | Amount | Date | Reference | Median / max latency per image |
|---|---|---|---|---|
| Clean (n = 40) | 39/40 | 39/40 | 40/40 | 0.60 s / 1.45 s |
| Degraded (n = 40) | 39/40 | 40/40 | 40/40 | 0.65 s / 1.19 s |

- **Latency:** host CPU (Apple silicon, Python, single process), including the pure-Python pre- and post-processing. It says nothing about a phone.
- **Misses:**
  - An extra space after the thousands comma (`60, 269.98`, Ayuthaya font): in the clean set, and on one degraded slip.
  - `ธ.ค.` read as `ร.ค.`: one clean slip.

  Every miss fails the slip parser, so the field stays "not read". None became a wrong valid value. Fixing space handling belongs to templates, not OCR.
- **Fixed during the spike:** before reading order was de-skewed, the degraded set scored 17/20 for SYNTHETIC-A amounts and dates, because rotated label and value boxes fell into separate rows. That is the cause of the de-skew step and its test.

These are invented layouts in desktop fonts. Real bank slips (fonts, logos, backgrounds, screenshots and photos) are not represented. PaddleOCR reports 82.68% line accuracy (a line counts as wrong if any character is wrong) for the Thai recognition model on its own test set, which is not slips.

## Release checks (2026-10-22)

- **Android:** `flutter build apk --release` with `JAVA_HOME` set to JDK 24 for the command only. It succeeded.
  - An earlier attempt failed because a concurrent `flutter test` regenerated the git-ignored `GeneratedPluginRegistrant.java` with `integration_test`. It passed when re-run alone.
  - **Merged manifest** (`build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml`): byte-identical to the 8f68bd1 release build. No `INTERNET`, no `ACCESS_NETWORK_STATE`, no new permission or component.
  - **Permissions:** `aapt2 dump permissions` (build-tools 37.0.0) lists only `com.izakat.mobile.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`, as before.
- **APK size:**

  | Build | Bytes | SHA-256 |
  |---|---|---|
  | Before (HEAD 8f68bd1) | 71,587,316 | `19fc554e…a67a1f`, as recorded in [packages.md](packages.md) |
  | After | 167,597,422 | `05f524444821e8ac6d386d8d915de2bcfdcdc2b7267e228e20fd3108d755ac0a` |
  | **Delta** | **+96,010,106 (+96.0 MB)** | |

  Breakdown of the compressed APK entries:

  | Component | Delta |
  |---|---|
  | arm64-v8a native | +28.79 MB (`libonnxruntime.so` 28.6 MB) |
  | armeabi-v7a native | +20.54 MB |
  | x86_64 native | +34.79 MB |
  | OCR assets | +11.81 MB |
  | Everything else | +0.03 MB |

  The x86 ONNX Runtime libraries are filtered out. An arm64 phone installing a per-ABI APK or an app bundle would get about **+40.6 MB**.
- **iOS:** `flutter build ios --release --no-codesign` succeeded.
  - SPM fetched the masic.ai ORT package at build time.
  - `Runner.app` grew from 24,022,973 to 71,545,579 bytes (**+47.5 MB**: ORT is linked statically into `Runner`, and the models are 12.7 MB).
  - `MinimumOSVersion` is 16.0.
  - The plugin's `PrivacyInfo.xcprivacy` bundle is present. No entitlement was added.
  - The build is unsigned, and no simulator or device ran it.

## Real-slip evaluation kit (for the user; not run by the implementer)

`integration_test/ocr_slip_eval_test.dart` uses the helper `integration_test/support/ocr_eval_candidates.dart`. It is debug and test tooling and is never part of a release build.

- **Who and where:** the phone's owner runs it on their own phone with their own slips. Nothing leaves the phone: the code opens no socket.
  - Debug and profile builds carry Flutter's tooling `INTERNET` permission for the connection to the computer, but the test sends only the count lines below.
  - Slip images stay in memory. The picker's temporary copies are deleted right after reading.
  - No slip text, value or image is printed, saved or logged.
- **Output:** only `OCR-EVAL` lines with image count, model load time, latency p50/p95/max, and per-field (amount, date, reference) counts of correct, incorrect and not-on-slip answers.

Steps:

1. Connect the phone (Android with USB debugging, or an iPhone with developer mode) and put it in airplane mode if you like; recognition is offline.
2. From `apps/mobile`, with the Flutter `PATH` and (Android) `JAVA_HOME` set as in the quickstart, run:
   `flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/ocr_slip_eval_test.dart -d <device-id>`
   Profile mode gives realistic timings. `flutter test integration_test/ocr_slip_eval_test.dart -d <device-id>` also works, in debug mode with slower timings. The driver times out after 20 minutes, so evaluate about 20 slips per run.
3. On the phone, tap **Pick slips** and choose your slips in the system photo picker.
4. For each slip, the slip is shown with what the engine read for one field at a time: amount, then date, then reference. Tap the value that matches the slip **exactly**. Tap **None matches** if no value is exactly right. Tap **Not on this slip** if the slip has no such field.
5. When "Done" appears, copy the `OCR-EVAL` lines from the computer's console into a new section of this file, with the phone model, OS version and the number of slips per bank. Do not paste slip content.

How to read the counts:
- **Accuracy:** "correct / (correct + incorrect)" per field approximates the engine's exact-read rate. It measures OCR only, not template extraction, which does not exist yet.
- **Gate:** PRD gate 2 (ACC-16) needs ≥95% exact amount and date per supported template, and p95 ≤5 s on agreed devices, on a consented held-out corpus. This kit is a first signal, not that corpus.

## Risks and open items

- **APK size:** +96 MB fat APK, +40.6 MB per arm64 device. A smaller ONNX Runtime package, such as a minimal build with only the operators these models need, would need a different plugin or a custom native build.
- **Main-thread inference:** the plugin runs `runInference` synchronously on the platform main thread on Android and iOS. Frames keep rendering, but touches may queue during recognition. An Android ANR is possible if one call takes more than 5 s on a slow phone. To be measured with the evaluation kit.
- **Kotlin Gradle Plugin:** Flutter warns that builds with KGP-applying plugins will fail in a future Flutter. An upgrade of the plugin or Flutter may be needed.
- **iOS supply chain:** the iOS ORT binary is a third-party repackaging (masic.ai) of Microsoft's pod archive, pinned by an SPM checksum. It is not Microsoft-signed.
- **Telemetry:** the ONNX Runtime 1.28.0 pin is load-bearing (≥1.29 enables telemetry); the release-scope test guards it.
- **Model copies in temporary storage:** the plugin copies the models (12.7 MB) to the app's temporary directory on first use and reuses them; the OS may evict them.
- **Untested on devices:**
  - EXIF orientation of camera photos: the platform decoder is expected to apply it, but this is untested.
  - HEIC decoding on Android.
  - Recognition of real slips, logos and backgrounds.
- **Licence notices:** registered since 2026-10-24, but no licence page is reachable in the app yet (see "Generic label-based template").
- **Field accuracy is unmeasured:** since 2026-10-24 only the generic label-based template reads fields, and it has not been measured on any real slip (D-02).
- **Detection input size:** detection resizing follows the models' `inference.yml` (long side ≤ 960). PaddleOCR's full pipeline instead scales the short side to at least 64, up to 4000 px. Larger inputs may help small slip text but cost time. Tune this with the evaluation kit.

## Generic label-based template (2026-10-24)

**Authority:** product-owner decision of 2026-10-24 ([user decisions](../../user-decisions-2026-10-22.md) row 9). It overrides the "empty production registry" part of D-02 only; the per-bank supported-slip matrix stays deferred.

**What changed.**
- `SlipTemplateRegistry.production` has no bank-specific template, and `GenericThaiSlipTemplate` (`GENERIC-TH-LABELS` v1, `lib/features/capture/domain/generic_slip_template.dart`, pure Dart) as its `fallback`.
- Precedence: a single matching bank-specific template wins over the generic one. Two matching bank-specific templates still give an unmatched slip, which the generic template does not settle. Rules: [data-model.md](../data-model.md), "Slip template contract".
- Unchanged: every field needs the user's confirmation, balance lines are dropped first, and field states are `read`, `notRead` and `ambiguous` as before. Dates are always `ambiguous`.
- Parser additions: the amount parser accepts a `฿` prefix, and `composeSaraAm` (`slip_parsing.dart`) composes NIKHAHIT + SARA AA.
  - `composeSaraAm` applies the same rule as `canonicalPassphrase` in the backup policy. That function is not imported, because `test/domain/passphrase_policy_test.dart` allows only `dart:` imports in the passphrase file.

**Source and attribution.** Label sets and the "label line or next two lines, stopping at a fee line" idea come from [thai-slip-ocr](https://github.com/wutthiwatth/thai-slip-ocr) (`ocr/ocr.go`, read 2026-10-24). They were rewritten in Dart; no Go code was copied.
- Licence: MIT, "Copyright (c) 2026 Wutthiwat". The `LICENSE` file was checked on 2026-10-24 (SHA-256 `9f3ad5c0…99ea1`).
- **Not adopted:**
  - the `time.Now()` fallback;
  - two-digit-year guessing (`+2000`/`+2500`): both BE and CE readings are offered instead;
  - the fixed-percentage amount crop region and the Tesseract retries;
  - the bare "first decimal anywhere" amount fallback;
  - the TrueMoney 7-Eleven reference timestamp: it assumes `20yy`, so it is skipped rather than offered as a date.
- Payee labels map to `counterpartyText`.

**Licence notices.** `lib/app/third_party_notices.dart` registers four verbatim upstream files from `assets/licenses/` with `LicenseRegistry`. `main()` calls it before `runApp`. `test/release_notices_test.dart` checks the registered entries and copyright lines, pins each file's SHA-256 and the exact file set, and checks the `pubspec.yaml` asset entry and the call order in `main`.

| File | Package on the licence page | Source (fetched 2026-10-24) | SHA-256 |
|---|---|---|---|
| `thai-slip-ocr.LICENSE.txt` | thai-slip-ocr | `wutthiwatth/thai-slip-ocr` `main/LICENSE` (MIT) | `9f3ad5c013ac2c5d831065287a53b517ad8f197fd50679b53508d38db5299ea1` |
| `onnxruntime.LICENSE.txt` | ONNX Runtime | `microsoft/onnxruntime` tag `v1.28.0`, `LICENSE` (MIT) | `2f07c72751aed99790b8a4869cf2311df85a860b22ded05fa22803587a48922c` |
| `onnxruntime.ThirdPartyNotices.txt` | ONNX Runtime | same tag, `ThirdPartyNotices.txt` (325,054 bytes) | `0e07b95f3a8d6230037707c5c4a2b554d12c4cb67369669ac255635528ffcee2` |
| `PaddleOCR.LICENSE.txt` | PaddleOCR PP-OCRv5 models | `PaddlePaddle/PaddleOCR` `main/LICENSE` (Apache-2.0, "Copyright (c) 2016 PaddlePaddle Authors"); the model cards say Apache-2.0 and ship no NOTICE | `3840c5c0c61c294264d2dd77b8777be6ddd90121ef4e0e64abcd22edea581d6e` |

- **Still open before distribution:** the app has no licence-page entry point (no `showLicensePage` or `AboutListTile`). One must be added, for example in settings, so these notices and Flutter's `NOTICES` reach the user. The notices add 338,569 bytes of assets.

**Synthetic label layouts (tests only).** The fixtures in `test/fixtures/generic_slip_cases.dart` imitate only label wording and line layout. No real slip, bank name, account or person was used.

| Fixture | Imitated label style |
|---|---|
| Style 1 `styleNextLine` | KBank-style: `เลขที่รายการ:` / `จำนวน:` / `ค่าธรรมเนียม:` with values on the next line |
| Style 2 `styleSameLine` | SCB-style: `รหัสอ้างอิง:` and `จำนวนเงิน` with the value on the same line, a spaced reference |
| Style 3 `styleEnglishLabels` | Krungsri-style English labels: `Amount (THB)`, `Fee`, `Ref. No.`, `To` |
| Style 4 `styleThaiDigits` | Paotang-style bill payment: `ยอดชำระทั้งหมด`, Thai digits |
| Style 5 `styleWallet` | TrueMoney-style wallet: `ยอดเงิน ฿…`, `เลขอ้างอิง`, two-digit-year numeric date |
| Style 6 `styleEnglishOnly` | English-only slip with a day/month-ambiguous date |

The tests also cover:
- OCR variants: decomposed SARA AM, and `ยอดชำระทังหมด` without MAI THO;
- a fee label between the amount label and its value;
- conflicting amounts, references and dates;
- agreeing amounts in two notations;
- balance lines;
- missing labels;
- unparseable values;
- the precedence rules.

`test/data/paddle_ocr_adapter_test.dart` runs `PaddleOcr` over a fake inference into the production registry: a label row and a value row become two lines, and the generic template reads them. `test/presentation/reports_test.dart` checks that the composed app's capture inbox uses the production registry.

**Verification (2026-10-24, host only).**
- Test-first: `test/domain/generic_slip_template_test.dart`, `test/release_notices_test.dart` and the changed `slip_parsing_test.dart` first failed to load (no implementation). Then they passed: 23/23, 3/3 and 22/22.
- Two mutations were each caught: dropping the label stop in the next-line window, and letting the generic template settle a conflict between two bank-specific templates.
- `flutter test` (full host suite) passed 1748/1748, up from 1720. `flutter analyze` found no issues, and `dart format` is clean.

**Accuracy on real slips is unmeasured.** This template is not supported-slip evidence (PRD §8 gate 2, ACC-16). Real slips may use other wording, put two columns on one row, or produce OCR errors in labels. Each would give `notRead` or a value the user must confirm or correct. The owner-run evaluation kit (above) and a consented corpus are still needed.

## IndraOCR (researched, not adopted)

The user-suggested IndraOCR (<https://github.com/datalab-to/indra>, v1.1.2 of 2026-10-20) is **PROPOSED, blocked** in [../package-proposals.md](../package-proposals.md) row 11:

- **Code:** Apache-2.0.
- **Weights:** a modified OpenRAIL-M licence, free for research, personal use and startups under $20M funding or revenue, and not usable competitively with Datalab's API.
- **Runtime:** a Python package (Linux and macOS) whose models download on first run. No official mobile runtime.
- **Thai:** only since v1.1.0 (2026-10-19).
