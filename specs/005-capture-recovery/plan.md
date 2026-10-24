# Implementation plan: Capture and recovery

**Date:** 2026-10-17 | **Feature:** 005-capture-recovery | **Branch:** no new branch created (documents on `002-core-ledger`)

**Input:** [specification](spec.md), [data model](data-model.md), [package proposals](package-proposals.md), [PRD](../PRD.md), [constitution](../../.specify/memory/constitution.md), [002 plan](../002-core-ledger/plan.md) and [002 contracts](../002-core-ledger/contracts/ledger.md).
**Status:** Technical planning only. No Dart code, no dependency change and no runtime result is claimed. The backup-cryptography design is feasible in principle with existing dependencies; Phase 1 must prove it with real SQLite3MultipleCiphers files before downstream work.

## Summary

Add three on-device capabilities to the 002 ledger prototype without adding any package:

1. A **confirmation inbox** fed through an `OcrPort` and an `ImageSourcePort`. The default adapters are manual entry and "no image source". Candidates post only through the existing `LedgerService` after explicit confirmation, with idempotent crash recovery and duplicate detection.
2. **Encrypted backup and restore.** A backup is a small plaintext header plus a SQLite3MultipleCiphers database encrypted under a key derived from the user's passphrase. Restore validates a staged copy, re-keys it under a fresh random device key and swaps it in through a resumable, marker-journalled procedure that never partially overwrites the live dataset.
3. **Reports and CSV export.** On-screen ledger summary, history and (via 004) payment history. A plaintext CSV is generated in memory only after a warning, and handed to an `ExportDeliveryPort`.

Every capability that needs a platform package sits behind a port with a fake: picking, share intake, discovery, real OCR, file import, share/save and PDF. Those packages are proposals awaiting approval.

## Technical context

| Concern | Decision |
|---|---|
| Language / SDK | Flutter 3.47.7 / Dart as vendored for 002 (`.tooling/flutter`); pins in `specs/002-core-ledger/validation/toolchain.md`. No pin changes. |
| Dependencies | **Unchanged:** drift 2.34.0, sqlite3 3.7.0 with `hooks.user_defines.sqlite3.source: sqlite3mc`, flutter_secure_storage 11.2.0, path_provider 2.1.6, path 1.9.1, intl 0.20.3. No additions; see [package-proposals.md](package-proposals.md). |
| Storage | Same encrypted Drift DB. Schema v1→v2 adds capture, attachment, backup/export history and restore-provenance tables ([data-model.md](data-model.md)). It is the first real migration and is tested against a v1 fixture. |
| Crypto | SQLite3MultipleCiphers 2.5.0 (bundled by the sqlite3 hook) for both live and backup files. SHA-256 for fingerprints and the container digest is implemented in-repo (`core/crypto/sha256.dart`, FIPS 180-4 vectors) because no hash is available from the SDK or the bundled SQLite build. |
| Platform ports | `OcrPort`, `ImageSourcePort`, `DocumentImportPort`, `ExportDeliveryPort`, `PdfRendererPort` (unimplemented), `PaymentHistorySource`, `AssessmentReportSource` (004). Fakes in `test/support/`. |
| UI | Same pattern as 002: Material, `ChangeNotifier` view models, `ListenableBuilder`, Navigator, constructor injection, Thai/English ARB. |
| Tests | Test-first host suites with real encrypted files (macOS host `libsqlite3mc.dylib` already used by 002 host tests). Emulator/device/accessibility/usability runs are deferred tasks. |
| Performance | Engineering targets measured on host/emulator only. Backup and restore of the 002 reference fixture (10,000 operations, no attachments) ≤10 s with visible progress. KDF open ≤2 s at 600,000 iterations on the emulator. OCR p95 ≤5 s is a PRD target, blocked until an engine is approved. |

## Constitution check

| Principle | Design evidence | Remaining acceptance |
|---|---|---|
| Personal bookkeeping first | Capture creates drafts that need confirmation; manual entry always works; no asset verification. | Scope conflict D-01 (AGENTS.md vs PRD) needs a user decision. |
| Financial records stay on device | OCR via on-device port only; images, OCR text and attachments in the encrypted DB; backups encrypted; plaintext CSV only on explicit action and never persisted; no network adapter; no `INTERNET` permission. | Emulator/device network and file inspection (deferred). Every package proposal must preserve the no-INTERNET manifest. |
| Explicit, reproducible history | Slip posts are ordinary 002 commands with source `slip`, stable command IDs and receipts; restore reproduces revisions exactly; no merge. | Fault-injection host suites. |
| Reviewed policy governs conclusions | Reports show 004 assessment content only through its port, labelled per 004/approval state; no outstanding-balance arithmetic without approved allocation rules. | 004 policy approval. |
| Simple, accessible, honest | Unreadable ≠ zero; blocked capabilities show "not available in this build"; backup screen states the same-install limitation. | Accessibility and usability human gates (deferred). |
| Evidence-led delivery | Phase 1 crypto spike is a hard gate; device/human tasks unchecked. | — |

No constitution exception is proposed. The dependency rule is honoured by ports and proposals.

## Project structure

Planned (not created by this document):

```text
apps/mobile/lib/
  core/crypto/sha256.dart                 # streaming SHA-256, no dependency
  features/capture/
    domain/        capture_item.dart, slip_fields.dart, slip_templates.dart,
                   slip_parsing.dart, duplicates.dart
    application/   capture_service.dart, ports.dart (OcrPort, ImageSourcePort)
    data/          capture_repository.dart
    adapters/      manual_entry_ocr.dart, unavailable_image_source.dart
    presentation/  inbox_screen.dart, capture_review_screen.dart
  features/recovery/
    domain/        backup_container.dart, passphrase_policy.dart,
                   backup_manifest.dart, recovery_outcomes.dart
    application/   backup_service.dart, restore_service.dart,
                   ports.dart (DocumentImportPort, ExportDeliveryPort)
    data/          backup_writer.dart, restore_stager.dart, restore_swap.dart,
                   outbox_store.dart
    adapters/      app_private_delivery.dart
    presentation/  backup_screen.dart, restore_screen.dart
  features/reports/
    domain/        report_models.dart, csv_writer.dart
    application/   report_service.dart, ports.dart (PaymentHistorySource,
                   AssessmentReportSource, PdfRendererPort)
    presentation/  reports_screen.dart, export_sheet.dart
  features/ledger/data/{ledger_database.dart, migrations.dart}   # schema v2
  features/ledger/domain/ledger_models.dart                      # EntrySource.slip
  platform/{dataset_bootstrap.dart, dataset_deletion.dart}       # marker v2, subdirectories
  l10n/app_{en,th}.arb
apps/mobile/test/{domain,data,platform,presentation,support,fixtures}/
apps/mobile/integration_test/{capture_inbox_test.dart, backup_restore_test.dart}
specs/005-capture-recovery/{spec.md, plan.md, data-model.md, tasks.md, package-proposals.md}
```

Capture, recovery and reports are separate features at their interfaces, as the constitution requires. They reach the ledger only through `LedgerService` and its read queries, except for two explicit infrastructure seams: the whole-file backup/restore of the encrypted DB, and the schema v2 tables.

## Capture inbox design

**Ports** (typed results, no exceptions across the boundary, no platform text):

- `ImageSourcePort.pick()` returns one of: `picked(bytes, mediaType)`, `cancelled`, `permissionDenied`, `permissionLimited`, `permissionRevoked`, `unavailable`, `tooLarge`, `failed`. The production adapter in this increment is `UnavailableImageSource`, which always returns `unavailable`. Share intake and discovery use the same result type through separate ports, also unavailable.
- `OcrPort.recognize(imageBytes)` returns `recognized(OcrText lines, engineId, engineVersion)`, `unavailable`, `unsupportedImage` or `failed`. `OcrPort.info` declares `onDevice: true`; a release-active check rejects any adapter that does not. The production adapter is `ManualEntryOcr`, which returns `unavailable`, so every field becomes `notRead`. `FakeOcr` in tests returns scripted text.

**Parsing.** `SlipTemplateRegistry` holds versioned `SlipTemplate`s. Each has an `id`, a `version`, a bank display name, `matches(OcrText)` and `extract(OcrText)`. The production registry is empty until the corpus decision (D-02); tests register `SYNTHETIC-A` and `SYNTHETIC-B`, which are clearly synthetic. (Changed 2026-10-24: the production registry has the generic label-based template as a fallback, behind any bank-specific template; see [data-model.md](data-model.md).) Rules:

- Amounts parse through the 002 `Money` string parser (no `double`).
- Dates use a Thai month-abbreviation table (ม.ค.–ธ.ค.) and full month names.
- A two-digit or four-digit BE year yields `ambiguous` candidates that require the 002 date-confirmation flow.
- Reference text is kept verbatim.
- A template returns `read` only for a field it matched exactly. Anything else is `notRead`.
- Balance-like text is never mapped to a ledger field.

**State machine** (persisted): `awaitingReview → confirming → posted`, `awaitingReview → dismissed`, any non-posted state → deleted (row removed). `confirming` stores `pendingCommandId` and a serialized command snapshot before calling `LedgerService.submit`:

| Submit result | Candidate state |
|---|---|
| `committed` / `alreadyCommitted` | `posted`, with the operation ID linked in the same local write. |
| `validationError` / `needsReview` / `conflict` | Back to `awaitingReview`; the command ID is cleared. The 002 contract checks the receipt first, so these results prove no commit. |
| `storageUnavailable`, or a crash | Stays `confirming`. Launch recovery resubmits the stored snapshot unchanged and settles from the receipt. |

The ledger operation and the inbox update are two transactions joined by the durable receipt. The same pattern already covers retry in 002, so `LedgerRepository` is not changed.

**Duplicates.** The fingerprint is SHA-256 of the exact image bytes, unique across non-deleted items. A probable duplicate is a query over candidates and confirmed operations, flagged on the candidate as links and never acted on automatically:

- same currency and amount (minor units), with effective date within ±1 calendar day; or
- an identical non-empty reference.

**Storage.** Images up to 15 MiB (D-07) are stored as BLOBs in `attachments` in the encrypted DB. Adapters must hand over bytes and delete any temporary copy they create. `izakat_dataset/capture_tmp/` is swept at launch. No image is re-encoded, because there is no image package.

**Posting.** The command is a 002 income, expense or transfer payload with `EntrySource.slip`. That source requires schema v2, because 002 currently defines `manual`, `template` and `pasted`. Date evidence carries the original slip text and the confirmed interpretation. An attachment link is written with the operation through a `capture_links` row in the inbox update.

## Backup cryptography feasibility

**Conclusion: feasible in principle with the existing dependencies; not yet proven.** Task T001 is a hard gate. Evidence gathered by read-only inspection on 2026-10-17:

1. `apps/mobile/pubspec.yaml` pins `sqlite3: 3.7.0` and sets `hooks.user_defines.sqlite3.source: sqlite3mc`, so the build hook downloads prebuilt SQLite3MultipleCiphers binaries whose hashes are listed in `sqlite3-3.7.0/lib/src/hook/asset_hashes.dart` (`libsqlite3mc.*`).
2. The host library `apps/mobile/.dart_tool/lib/libsqlite3mc.dylib` contains these strings:
   - versions: `SQLite3 Multiple Ciphers 2.5.0`, `3.53.4`;
   - cipher schemes: `chacha20`, `sqlcipher`, `aes128cbc`, `aes256cbc`, `ascon128`, `aegis*`;
   - parameters and pragmas: `kdf_iter`, `hexkey`, `hexrekey`, `rekey`, `cipher_salt`, `plaintext_header_size`, `hmac_check`, `tcost`/`mcost`/`pcost` (Argon2 parameters for AEGIS);
   - SQL functions: `sqlite3mc_config`, `sqlite3mc_codec_data`;
   - the backup-API guard message `backup is not supported with incompatible source and target databases`.

   No `sha3`/`shathree` strings exist, so no SQL hash function is available.
3. `sqlite3-3.7.0/lib/src/database.dart:187` exposes `Stream<double> backup(Database toDatabase, {int nPage = 5})`, the SQLite online backup API, in Dart.
4. `encrypted_connection.dart` already does the following:
   - pins `PRAGMA cipher = 'chacha20'` and keys with `PRAGMA hexkey` from 32 random bytes;
   - checks `application_id 0x495a4b31` and runs `PRAGMA quick_check`;
   - forces `temp_store = MEMORY`;
   - fails closed when `PRAGMA cipher` is unreported.

   The backup and restore paths reuse this guard.

**Selected design (D-05):**

- **Scheme.** Backup files use the same `chacha20` scheme as the live DB: ChaCha20 with a Poly1305 per-page tag, which is authenticated encryption. Key derivation is SQLite3MultipleCiphers' PBKDF2-HMAC-SHA256 with a random per-file salt held by the codec. The scheme details must be re-confirmed against 2.5.0 documentation in T001.
- **Why not AEGIS.** The same scheme and page size keep the source and target page layouts (reserved bytes) identical, so the online backup API copies between them in both directions. AEGIS uses Argon2id, which is stronger against offline guessing, but has a different page layout, so it would need the ATTACH-and-copy fallback below. T001 measures it as an option.
- **Iterations.** `kdf_iter = 600000` (current OWASP guidance for PBKDF2-HMAC-SHA256), stored in the container header. Restore accepts 100,000–10,000,000 so a damaged header cannot cause an unbounded KDF.
- **Key material.** Passphrase bytes are the UTF-8 encoding of the canonicalised passphrase, supplied with `PRAGMA hexkey`. Hex digits only, so there is no SQL quoting and the statement is never logged.
- **Configuration order.** On a fresh connection to the target: `PRAGMA cipher='chacha20'`, then `PRAGMA kdf_iter=600000`, then `PRAGMA hexkey=…`. T001 proves the iteration count takes effect: a file written with 600,000 must **fail** to open with the default count.

**Fallbacks if T001 disproves a step.** Each would be recorded in an amended plan before continuing:

- (a) `ATTACH DATABASE … AS bk KEY …` plus schema replay and `INSERT … SELECT`, inside the owner connection;
- (b) `VACUUM INTO` with SQLite3MultipleCiphers URI parameters.

If none produces an authenticated, passphrase-keyed file that fails under the wrong password or wrong iteration count, mark backup/restore **blocked** and return to the user. Do not substitute an unreviewed cipher.

**Passphrase policy (D-06).** **Status: OPEN.** The rules below are the engineering proposal implemented by T012 (`recovery/domain/passphrase_policy.dart`); the user has not confirmed D-06, and changing it changes only that file and its tests.

- 12–128 Unicode scalar values, counted after canonicalisation.
- Allowed characters: printable ASCII U+0020–U+007E and Thai U+0E01–U+0E5B, excluding the unassigned U+0E3B–U+0E3E. Other scripts, emoji, controls and combining Latin marks are rejected with an explanation. Without a normalisation package this avoids byte-differing but visually identical passphrases; Thai has no canonical decompositions, so NFC is not needed for it.
- The sequence U+0E4D U+0E32 is canonicalised to U+0E33 (SARA AM). Every rule applies to the canonical form.
- **Raw-key syntax is rejected (T001 finding, 2026-10-17; a safety rule, not part of the open D-06 choice).** A canonical passphrase beginning `raw:` (case-sensitive), `x'` or `X'` is refused, at creation and at restore. SQLite3MultipleCiphers 2.5.0 (`sqlite3mcExtractRawKey`) treats such key bytes as a raw key and skips PBKDF2, and with `raw:` plus 48 characters the salt also comes from the passphrase. Rejecting the whole prefix is simpler and stricter than matching the library's exact lengths. Evidence: [validation/crypto-spike.md](validation/crypto-spike.md#keying-semantics).
- Restore applies only the safety rules (non-empty, no raw-key syntax), so a later D-06 change never strands an existing backup; a wrong passphrase still fails at V4.
- No storage, no logging. The byte buffer is zero-filled after keying. Dart strings cannot be zeroised, as already documented in 002.

## Backup container and procedure

The container layout is in [data-model.md](data-model.md#backup-container). The header holds magic, versions, scheme/KDF IDs, `kdf_iter`, page size, payload length, flags and a SHA-256 over header and payload. The payload is the encrypted DB. The manifest is a `backup_manifest` table inside the payload.

1. **Preflight.** Dataset open; passphrase validated twice; warning acknowledged. Sweep stale `outbox/*.part` and `staging/`.
2. **Snapshot.** Hold the `LedgerService` write gate so writes queue and nothing writes mid-backup. In a worker isolate, open a second read-only verified connection to `ledger.db` using the same cipher guard and device key. Open a new target file `outbox/<id>.payload.part` with the backup configuration. Run `source.backup(target)` (chunked, with progress) and record the ledger revision read under the gate.
3. **Manifest.** In the target, create `backup_manifest`, insert the manifest (data model) and run `PRAGMA integrity_check`. Close both connections and release the write gate.
4. **Container.** Stream the header placeholder, then the payload, into `outbox/<id>.izkbak.part` while computing SHA-256. Write the final header, flush, `fsync` (via `RandomAccessFile.flush`) and rename atomically to `outbox/izakat-backup-<yyyyMMdd-HHmm>.izkbak`. The name holds no financial content.
5. **Verify.** Run the full restore validation (steps V1–V7 below) against the finalised file in a scratch staging directory. Delete the scratch copy. Only then record `backup_history(outcome=verified)` and report success.
6. **Delivery.** Explicit "Save or share" through `ExportDeliveryPort`. The current adapter `AppPrivateDelivery` returns `notAvailableInThisBuild`, and the backup stays in the outbox. Retention: at most 3 verified backups; creating a 4th asks before removing the oldest.

Termination at any step leaves only `.part` files or scratch staging, removed at the next launch. The live DB is only read.

**Amendment (T013, 2026-10-18).** Steps 4 and 5 run in the opposite order. The flushed work file `outbox/<id>.izkbak.part` is verified (V1–V7, manifest equal) and only then renamed, so a listed container is always verified. Details: [validation/backup-restore.md](validation/backup-restore.md#decisions).

## Restore design

**Validation**, run on a staged copy at `izakat_dataset/staging/<restoreId>/` (inside the already-excluded dataset directory):

| Step | Check | Outcome on failure |
|---|---|---|
| V1 | Size ≥ 8 bytes, magic (a correct magic in a file shorter than the header is a truncation: `damaged`) | `notABackup` |
| V2 | Container version, scheme ID, KDF ID; `kdf_iter` in range; payload length equals file size minus header | `incompatibleNewer` / `incompatibleFormat` / `damaged` |
| V3 | SHA-256 digest over header and payload (streaming) | `damaged` |
| V4 | Extract the payload to `payload.db`; open with the passphrase. Page-1 decryption fails | `wrongPassword` (the digest already passed, so damage is excluded) |
| V5 | `application_id`, `PRAGMA integrity_check`, manifest present and well-formed | `damaged` |
| V6 | Manifest format version; schema version newer than build, or older than the minimum supported; unknown 004 policy IDs (per 004 rules; until defined) | `incompatibleNewer` / `incompatibleOlder` / `incompatibleNewer` |
| V7 | Write failures | `storageFull` / `ioFailure` |

Every failure deletes `staging/<restoreId>/`. The live dataset is never opened for writing.

**Confirmation.** Show the manifest summary (created-at, app version, schema version, record counts, attachment count; no amounts). Require explicit "Replace my current records". Offer "Back up current records first". Over an unavailable dataset, require the 002 reset confirmation (FR-019).

**Preparation.** Everything happens inside staging; the live dataset is untouched.

1. Generate a new dataset ID and a 32-byte random key. Write it to `KeyStore` under alias `(newId, 1)`; failure aborts and removes the alias.
2. Create `restored.db` through the standard live open (`createNew`, cipher guard, `hexkey`).
3. Run `payload.backup(restored)`.
4. In one transaction:
   - drop `backup_manifest`;
   - set `dataset_meta.dataset_id/generation` to the new identity;
   - insert a `restore_provenance` row.
5. If the schema is older, run the 002 migration plan on `restored.db`.
6. Close, then reopen through `NativeEncryptedDatabaseOpener(openExisting)` and run `integrity_check`.

**Swap.** Resumable and journalled in the marker. The marker gains format 2 and a `restore` field: [data-model.md](data-model.md#bootstrap-marker-format-2).

| # | Step | If interrupted after this step |
|---|---|---|
| S0 | Write marker `{old identity, ready, restore: {restoreId, newId, newGeneration: 1, phase: prepared}}` | Roll back: delete staging and new key; clear `restore`. |
| S1 | Quiesce and close the live DB (002 deletion quiesce path). Abort if a hot `-journal` exists; reopen and close normally first so SQLite rolls it back. | Same as S0. |
| S2 | Rename `ledger.db` and any sidecars to `staging/<id>/previous.db*` | Roll back: rename `previous.db*` back. |
| S3 | Rename `staging/<id>/restored.db` to `ledger.db` | Roll forward: next step. |
| S4 | Write marker `{newId, 1, ready, cleanup: {retiredKeyAlias, restoreId}}` (atomic marker write as in 002) | Roll forward: cleanup. |
| S5 | Delete old key alias, then `staging/<id>/`; write marker without `cleanup` | Repeat S5. |

Resume decides only from durable facts: marker phase plus which of `ledger.db`, `previous.db` and `restored.db` exist. Before S4 it also confirms that `ledger.db` opens with the expected key. When the facts are inconsistent, the app enters 002's unavailable/recovery state, deletes nothing and never guesses.

The 002 bootstrap and deletion state machines are extended to run restore resume before any normal open. Deletion during a pending restore removes both identities' files and keys.

## Reports and export design

- **On-screen.** Ledger summary (002 `readLedgerView`), history (002 `queryHistory`) and payment history (`PaymentHistorySource`, 004). No new arithmetic: totals come from 002 projections. Assessment sections come from `AssessmentReportSource` (004) only. Until 004 adapters exist, the payment and assessment sections show "Available after Zakat planning is installed".
- **CSV.** One file per report kind, built in memory as bytes:
  - UTF-8 with BOM and CRLF line endings; RFC 4180 quoting.
  - The header row uses stable English snake_case column IDs.
  - `meta` rows come first: scope statement, label, generated-at, as-of, language, app version, prototype/synthetic flag. Data rows follow.
  - Amounts are positive decimal strings from minor units at the currency's precision, with a `direction` column and no grouping. `double` is never used.
  - Dates are ISO `YYYY-MM-DD` with a precision column.
  - Missing values are an empty cell plus a `status` value (`unknown`, `stale`, `undecided`, `excluded`), never `0`.
  - Formula-injection guard: any text cell starting with `=`, `+`, `-`, `@`, TAB or CR is prefixed with `'`.
- **Delivery.** Export requires a fresh warning acknowledgement. Bytes go straight to `ExportDeliveryPort.deliver(name, mediaType, bytes)`. No plaintext file is written by iZakat. If a future adapter needs a file (for example a share-sheet `FileProvider`), it writes into `izakat_dataset/outbox/tmp/`, deletes after the adapter returns and is swept at launch. The adapter's proposal must document this. `AppPrivateDelivery` returns `notAvailableInThisBuild` for plaintext exports.
- **PDF.** `PdfRendererPort` is declared but unimplemented (proposal `pdf`; Thai shaping verification, D-09).

## Lifecycle, privacy and deletion

- **Directories.** New subdirectories `capture_tmp/`, `staging/` and `outbox/` live inside `izakat_dataset/`. Existing Android `backup_rules.xml`/`data_extraction_rules.xml` exclusions and the iOS directory exclusion already cover them. Tasks add regression tests that the paths stay inside the excluded directory.
- **Deletion.** `DatasetFileSystem.datasetEntries`/`deleteEntry` are extended to remove subdirectories recursively and verify absence. The wording adds: "Backups or exports you saved or shared elsewhere, and original photos, are not deleted."
- **Lifecycle.** Backgrounding during backup or restore cancels at the next safe point: before S0 for restore, any step for backup. The work resumes or cleans up on return. The privacy cover and `FLAG_SECURE` are unchanged.
- **Logging.** Diagnostics allowlist adds only non-financial outcome codes: `wrongPassword`, `damaged` and the like. No path, passphrase, OCR text, amount or file name is logged.
- **Network.** No adapter in this increment opens a socket. The release-active guard for `OcrPort.info.onDevice` and the merged-manifest check (no `INTERNET`) are task-level verifications.

## Delivery phases

### Phase 1: Feasibility and foundation (hard gate, host)

- **What:**
  - T001: backup-crypto spike with real SQLite3MultipleCiphers files on the host.
  - T002: in-repo SHA-256.
  - T003: schema v2 migration.
- **Verification:**
  - Wrong passphrase and wrong `kdf_iter` fail.
  - Tampering with a byte fails.
  - No plaintext marker appears in the file.
  - The backup API works in both directions.
  - Re-keyed restore opens through the live opener.
  - SHA-256 passes FIPS 180-4 vectors.
  - v1→v2 migration passes with rollback.
- **Exit:** stop backup and restore work if T001 fails without an approved fallback.

### Phase 2: Capture inbox (US1, US2)

- **What:** domain, parsing, duplicates, repository, service, ports and fake/manual adapters, then UI.
- **Verification:** host tests for ACC-01–04.

### Phase 3: Backup and restore (US3, US4)

- **What:** container codec, passphrase policy, backup service, restore validator, marker v2 swap and resume, deletion extension, then UI.
- **Verification:** host tests for ACC-05–09 and ACC-12, with fault injection at every step.

### Phase 4: Reports and export (US5)

- **What:** report queries, CSV writer, delivery port, then UI. The payment history adapter follows 004.
- **Verification:** host tests for ACC-10–11.

### Phase 5: Deferred validation and blocked adapters

- **What:**
  - emulator suites;
  - privacy and network inspection;
  - accessibility and usability;
  - OCR corpus accuracy;
  - an adoption task for each approved package.
- **Status:** all unchecked. Human and device gates are open per the 2026-10-17 policy. Package tasks are blocked on approval.

## Requirement-to-verification map

| Requirements | Acceptance coverage |
|---|---|
| FR-001–005 | ACC-01, ACC-02: state machine, fake OCR, confirmation and crash-recovery suites. |
| FR-006–007 | ACC-03: fingerprint/probable-duplicate suites. |
| FR-008, FR-027 | ACC-04: port-outcome suites; package proposals. |
| FR-009–010 | ACC-02, ACC-12, ACC-13: no observation from slips; storage only in DB; temp sweep. |
| FR-011–015 | ACC-05, ACC-06: container, crypto spike, termination suites. |
| FR-016–019 | ACC-07–09: restore validation, swap fault injection, round-trip equality. |
| FR-020–023 | ACC-10: report fixtures; 004 port fakes. |
| FR-021 | ACC-11: CSV writer and delivery suites. |
| FR-024 | ACC-12: deletion suites. |
| FR-025 | ACC-13 (deferred device/emulator), host log/manifest checks. |
| FR-026 | ACC-14 (deferred human). |
| PRD §7 OCR targets | ACC-16 (blocked). |

## Complexity and open gates

The marker-journalled swap is the main new complexity. A simpler "delete then copy" restore would violate "no partial overwrite after a failed restore". Two transactions joined by a receipt avoid changing `LedgerRepository`. The in-repo SHA-256 (about 150 lines, vector-tested) is the only crypto primitive written by hand. It is used for integrity and fingerprints, not for confidentiality; confidentiality and authentication come from SQLite3MultipleCiphers.

Open gates are listed in [spec.md](spec.md#open-decisions): D-01 to D-12. The following stay open after this increment's tasks:

- the device gate inherited from 002 (T003–T005 there);
- the PRD security review of storage, exports and restoration;
- cross-device recovery, which needs an approved delivery and import adapter;
- the supported-slip matrix.
