# Capture and recovery: validation index and INCOMPLETE handoff (T031)

**Recorded:** 2026-10-18.

**Handoff status:** incomplete. T031 stays unchecked because T023 (the recorded host gate), the deferred emulator and human tasks (T011, T018, T024–T026) and the tasks blocked on package approval (T027, T030) are open. ACC-13 to ACC-16 are open. **Update 2026-10-22:** T028 (image source only) and T029 were completed on the host with the three packages the user approved that day ([packages.md](packages.md)). The same day the product owner approved an on-device OCR spike (`flutter_onnxruntime` with bundled PaddleOCR Thai models, [ocr-spike.md](ocr-spike.md)); T027 stays open.

This page indexes the evidence that exists. **All of it is host evidence** (macOS test runner, real SQLite3MultipleCiphers files for crypto, storage and restore; fakes only for OCR and platform adapters). No emulator, simulator, physical device, accessibility, native-Thai or usability evidence exists for this feature.

> **Scope statement.** Nothing in this handoff, the task list or the evidence implies:
> - a production, distribution or security-review claim: the backup cipher choice is unreviewed, and builds are debug-signed or unsigned;
> - store publication;
> - scholar approval or a certified obligation: reports carry the provisional, UNAPPROVED `provisional-2026.1` labels from 004 and show no outstanding obligation;
> - working OCR: since 2026-10-22 the PaddleOCR spike recognises text on the device ([ocr-spike.md](ocr-spike.md)), and since 2026-10-24 a generic label-based template can read fields that the user must confirm, but its accuracy on real slips is unmeasured, no slip is "supported" (D-02) and no real slip has been evaluated;
> - cross-device recovery on a device: since 2026-10-22 the share and import adapters exist and a backup moves between two installs on the host ([packages.md](packages.md)), but no emulator or device has run it (T018).
>
> Device and human gates are deferred under the prototype device policy of 2026-10-17 (emulator-substituted evidence later; see [002 plan](../../002-core-ledger/plan.md) Phase 1). Human gates are unchanged.

## Validation documents

| File | What it records |
|---|---|
| [crypto-spike.md](crypto-spike.md) | T001 (2026-10-17): backup-crypto spike on the bundled SQLite3MultipleCiphers 2.5.0 (ChaCha20-Poly1305, PBKDF2); AEGIS/Argon2id and fallback paths not exercised |
| [capture-domain.md](capture-domain.md) | T005–T006 (2026-10-17): capture item state machine, slip parsing, duplicate fingerprints |
| [ports-and-csv.md](ports-and-csv.md) | T004 ports, T020 CSV writer, T019 report service and T022 004 report sources |
| [backup-domain.md](backup-domain.md) | T002, T012 (2026-10-17): container format, in-repo SHA-256, passphrase policy |
| [capture-persistence.md](capture-persistence.md) | T003, T008, T009 (2026-10-18): schema v3, capture repository and service |
| [backup-restore.md](backup-restore.md) | T013–T016 (2026-10-18): backup service, restore validation, swap, round trip, deletion of new directories |
| [presentation.md](presentation.md) | T010, T017, T021: inbox, review, backup, restore and reports screens |
| [thai-string-review.md](thai-string-review.md) | Native Thai review sheet for the 173 new keys, plus 7 added and 5 revised on 2026-10-22 (T025). Not reviewed |
| [packages.md](packages.md) | T028 (image source), T029 (2026-10-22): installation of `image_picker`, `file_selector`, `share_plus`; pub.dev checks, licences, transitive additions, release APK merged-manifest diff, adapters, host tests |
| [ocr-spike.md](ocr-spike.md) | T027 spike (2026-10-22): `flutter_onnxruntime` and bundled PaddleOCR PP-OCRv5 models; licences, provenance and SHA-256, network review, iOS 16 minimum, host tests, synthetic evaluation (not slip-matrix evidence), release builds, and the owner-run real-slip evaluation kit |

Planning documents: [spec](../spec.md), [plan](../plan.md), [data model](../data-model.md), [package proposals](../package-proposals.md), [tasks](../tasks.md). Upstream: [004 handoff](../../004-zakat-planning/validation/README.md). There is no `host.md`: T023 has not been recorded.

## Acceptance (ACC-01 ... ACC-16)

Test files are under `apps/mobile/test/`. Counts are those recorded in the linked documents on the dates given; re-run for current numbers.

| ACC | Passing host evidence that exists | Still required to pass |
|---|---|---|
| ACC-01 No balance change before confirmation; one posting | `data/capture_service_test.dart` (27), `data/capture_repository_test.dart` (13), `domain/capture_item_test.dart` (31), `presentation/capture_test.dart` (15) ([capture-persistence.md](capture-persistence.md), [capture-domain.md](capture-domain.md)) | Emulator run (T011) |
| ACC-02 Fake-OCR fixtures, manual adapter, dates, slip balances | `domain/slip_parsing_test.dart` (21), `data/capture_service_test.dart`, `presentation/capture_test.dart` | Real OCR on a held-out corpus (ACC-16, T027) |
| ACC-03 Duplicates | `domain/duplicates_test.dart` (22), `data/capture_service_test.dart` | None on the host |
| ACC-04 Port outcomes | `domain/ports_contract_test.dart` (20), `presentation/capture_test.dart`, `data/image_source_adapter_test.dart` (10; image_picker adapter over a fake channel, 2026-10-22) | Picker and camera on emulators, permission denial and revocation (T011); share intake and discovery not approved |
| ACC-05 Backup round trip, header, wrong password | `domain/backup_container_test.dart` (50), `domain/passphrase_policy_test.dart` (19), `data/backup_service_test.dart` (17), `data/backup_crypto_spike_test.dart` (10) | Cipher and passphrase approval (D-05, D-06); security review |
| ACC-06 Termination during backup | `data/backup_service_test.dart` | Emulator force-stop at each step (T018) |
| ACC-07 Corrupt, wrong, newer or older backups | `data/restore_validation_test.dart` (42) | None on the host |
| ACC-08 Restore interrupted at every swap step | `platform/restore_swap_test.dart` (33) | Emulator force-stop (T018) |
| ACC-09 Restored dataset equals source | `data/restore_roundtrip_test.dart` (6), `data/restore_capture_test.dart` (4), `data/restore_planning_test.dart` (4) | Restore on an emulator (T018) |
| ACC-10 Report fixtures, payment history | `data/report_service_test.dart` (19), `data/zakat_report_sources_test.dart` (4), `presentation/reports_test.dart` (19) | Reviewer approval of report wording with 004 |
| ACC-11 CSV export | `domain/csv_writer_test.dart` (20), `data/report_service_test.dart`, `presentation/reports_test.dart`, `data/delivery_adapter_test.dart` (13; share_plus adapter, 2026-10-22) | Share sheet on emulators (T024); assessment CSV needs a schema change and a decision |
| ACC-12 Deletion of new directories | `platform/deletion_subdirectories_test.dart` (12) | Emulator run |
| ACC-13 No INTERNET, no sockets, no logging | `release_scope_test.dart` (package closure with exact transitive exemptions, plugin manifests, main manifest, socket scan, wording); release APK merged manifest has no `INTERNET` or new permission (2026-10-22, [packages.md](packages.md)) | **Deferred (T024):** sockets and logs on emulators; backup exclusion of new directories |
| ACC-14 Accessibility | None | **Deferred human gate (T025).** Review sheet: [thai-string-review.md](thai-string-review.md) |
| ACC-15 Usability | None | **Deferred human gate (T026)** |
| ACC-16 OCR accuracy 95% and p95 5 s | None on real slips. Synthetic slips only, through a Python reference of the same pipeline ([ocr-spike.md](ocr-spike.md)) | **Open (T027):** owner-run evaluation on the user's phone, consented corpus and supported-slip matrix (D-02); engine is a spike (D-03) |

Counts for the suites came from separate runs. The host gate (T023, one recorded run of format, gen-l10n, build_runner, analyze and the full suite with the grep checks) is not recorded.

## Tasks T001-T031

Checked: 22. Open: 2 (T023, T031). Deferred: 5 (T011, T018, T024, T025, T026). Blocked: 2 (T027, T030). Total: 31.

| Tasks | Status | Evidence level | Blocking gate |
|---|---|---|---|
| T001–T010, T012–T017, T019–T022 Spike, container, ports, schema v3, capture domain and service, screens, backup, restore, deletion, CSV, reports | **Checked** | Host (documents above) | None for the host claim |
| T011 Capture stories on emulators | Deferred (emulator) | None | Emulator run |
| T018 Backup and restore on emulators with force-stop | Deferred (emulator) | None | Emulator run |
| T023 Host gate | Open | Per-task runs only | Record one gate run in `validation/host.md` |
| T024 Privacy, network, manifest and logs on emulators | Deferred (emulator) | Static checks only | Emulator run |
| T025 Accessibility and Thai review | Deferred (human) | Review sheet only | Testers; native Thai reviewer |
| T026 Usability | Deferred (human) | None | Participants and authorization |
| T027 OCR engine and supported-slip matrix | Blocked | None | D-02, D-03 |
| T028 Image-source, share-intake, discovery adapters | **Checked** (image source only, 2026-10-22) | Host ([packages.md](packages.md)) | Emulator runs (T011); share intake and discovery packages not approved (D-04, D-08) |
| T029 Delivery and import adapters | **Checked** (2026-10-22) | Host ([packages.md](packages.md)) | Emulator runs (T018, T024) |
| T030 PDF renderer | Blocked | None | D-09 |
| T031 Handoff | **Incomplete** (this page) | None | Everything above |

## Limitations

- **Host only.** No emulator, simulator or device ran capture, backup, restore or reports. Backup exclusion of the new directories and the merged manifest are untested outside the host.
- **Backups leave the device only through the share sheet** (2026-10-22). Until the user saves or shares a copy, a backup is a same-install restore point; the backup screen says so (`backupKeepCopyElsewhere`). Cross-device restore is proven on the host only. The hand-off file is deleted when the share sheet returns; whether every share target has read it by then is unverified on devices.
- **No OCR.** `ManualEntryOcr` reads nothing. The production template registry is empty. Share intake and discovery are unavailable (`UnavailableImageSource`); the photo picker and camera use `image_picker` (2026-10-22).
- **Cipher unreviewed.** ChaCha20-Poly1305 with PBKDF2-HMAC-SHA256 (600,000 iterations) was chosen for backup-API compatibility. AEGIS/Argon2id timing and the ATTACH-and-copy and `VACUUM INTO` fallbacks were not exercised ([crypto-spike.md](crypto-spike.md)). No security review has been done.
- **Passphrase policy** is a proposal (at least 12 characters, printable ASCII, space and the Thai block). Passphrases beginning `raw:`, `x'` or `X'` are always rejected because SQLite3MultipleCiphers skips the KDF for them.
- **CSV and PDF.** Only plaintext CSV exists, behind an explicit acknowledgement. There is no PDF. Assessment CSV is not built.
- **Known host flakes.** A 004 SIGKILL test timed out once under overlapping runs ([capture-persistence.md](capture-persistence.md)). In a full run on 2026-10-18 six `capture_test.dart` and `recovery_test.dart` cases failed under load, and both files pass when run alone (15 and 24 tests). The cause is not identified.
- **Dependencies.** `image_picker 1.2.4`, `file_selector 1.1.0` and `share_plus 13.3.1` were added on 2026-10-22 by user decision ([packages.md](packages.md)); nothing else. SHA-256 is an in-repo implementation checked against FIPS 180-4 vectors.

## Reproduce

From `izakat-thailand/apps/mobile` (see [002 quickstart](../../002-core-ledger/quickstart.md)):

```sh
export PATH="$PWD/../../.tooling/flutter/bin:$PATH"   # vendored Flutter 3.47.7 / Dart 3.13.5
flutter pub get
flutter gen-l10n
dart run build_runner build
find lib test integration_test tool -name '*.dart' ! -name '*.g.dart' ! -name 'app_localizations*.dart' -print0 \
  | xargs -0 dart format --output=none --set-exit-if-changed
flutter analyze
flutter test test/domain test/platform/restore_swap_test.dart test/platform/deletion_subdirectories_test.dart
flutter test test/data/backup_service_test.dart test/data/restore_validation_test.dart test/data/restore_roundtrip_test.dart \
  test/data/capture_service_test.dart test/data/report_service_test.dart
flutter test test/presentation/capture_test.dart test/presentation/recovery_test.dart test/presentation/reports_test.dart
flutter test                                            # whole host suite
git diff --stat HEAD -- pubspec.yaml pubspec.lock       # must be empty (pins of 2026-10-22: packages.md)
```

## Open decisions

| Decision | Where recorded | Blocks |
|---|---|---|
| D-01 Scope conflict: `AGENTS.md` (cash, bank, e-wallet) versus PRD v1.1 and the constitution (investment accounts) | [spec](../spec.md) | User to reconcile |
| D-02 Supported-slip matrix: consented, redacted real slips per bank template | [spec](../spec.md) | T027, ACC-16 |
| D-03 OCR engine (Tesseract, ML Kit or platform-native). ML Kit text recognition does not support Thai script | [spec](../spec.md), [package-proposals.md](../package-proposals.md) | T027 |
| D-04 Image picker, share intake, file import and delivery. **Picker, import and delivery decided 2026-10-22** (packages installed); share intake still open | [spec](../spec.md), [package-proposals.md](../package-proposals.md) | Share intake (`receive_sharing_intent` not approved) |
| D-05 Backup cipher: ChaCha20-Poly1305/PBKDF2 or AEGIS/Argon2id | [spec](../spec.md), [crypto-spike.md](crypto-spike.md) | ACC-05, any security claim |
| D-06 Passphrase policy (length, characters, Thai SARA AM canonicalisation). Still OPEN; T012 implements the proposal | [spec](../spec.md), [backup-domain.md](backup-domain.md) | ACC-05 |
| D-07 Attachment retention and the 15 MiB cap | [spec](../spec.md) | Backup size, T028 |
| D-08 Optional photo discovery and Android broad media permission | [spec](../spec.md) | T028 |
| D-09 PDF export with correct Thai shaping | [spec](../spec.md), [package-proposals.md](../package-proposals.md) | T030 |
| D-10 Payment and assessment schema from 004 | [spec](../spec.md), [004 ports](../../004-zakat-planning/validation/ports.md) | Consumed through the 004 adapters; wording review with 004 |
| D-11 SHA-256 source: in-repo or approve `crypto` as a direct dependency | [spec](../spec.md), [package-proposals.md](../package-proposals.md) | User (package policy) |
| D-12 Device, accessibility and usability validation deferred | [spec](../spec.md) | T011, T018, T024–T026 |
| Package proposals: three of the nine installed on 2026-10-22; the other six (OCR, share intake, discovery, `pdf`, `crypto`) are not approved | [package-proposals.md](../package-proposals.md) | T027, T030, share intake, discovery |
| Assessment CSV export | [ports-and-csv.md](ports-and-csv.md) | Needs a schema change and a decision |
| Native Thai review of the 173 new strings | [thai-string-review.md](thai-string-review.md) | T025, ACC-14 |
