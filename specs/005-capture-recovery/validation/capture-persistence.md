# T003, T008, T009 schema v3, capture repository and service: evidence

**Recorded:** 2026-10-18
**Branch:** `005-backup-spike` (worktree `izakat-wt-005`, based on `c689e25`)
**Scope:** host only, synthetic data only. Real SQLite3MultipleCiphers 2.5.0 files through the host library, the production opener, bootstrap, launch sweep and storage lifecycle, the real `LedgerService` and planning repository, and `FakeOcr`/`FakeImageSource`. No UI, ARB, route, `lib/features/zakat` or `pubspec.yaml` change. Emulator and device runs stay deferred (T011, T018).

## Schema ordering

004 landed first as schema v2, so this step is **schema v3** (004 data-model "Schema version ordering", rule 1). It upgrades a real v2 database and, through every step, a real v1 database (rule 3). It touches no 004 table, and its rebuild of `operation_revisions` keeps every 002 and 004 trigger byte for byte (rule 2). `payment_attachments`, owned by 004, is created here because this step lands second (rule 4).

## Files

| Task | Production | Tests |
|---|---|---|
| T003 | `lib/features/ledger/data/ledger_database.dart` (10 tables, two widened CHECKs), `lib/features/ledger/data/migrations.dart` (`captureSchemaVersion = 3`, `captureSchemaStep`, `captureSchemaTriggers`, upgrade with foreign keys off), `lib/features/ledger/domain/ledger_models.dart` (`EntrySource.slip`), regenerated `ledger_database.g.dart` | `test/data/migrations_capture_test.dart`, `test/fixtures/schema_v2_fixture.dart` (new); `test/data/migrations_planning_test.dart`, `test/fixtures/schema_v1_fixture.dart`, `test/support/service_harness.dart` (adapted) |
| T008 | `lib/features/capture/data/capture_repository.dart`; `lib/features/capture/domain/duplicates.dart` (`DuplicateFlag.restore`, `sameLink`) | `test/data/capture_repository_test.dart` |
| T009 | `lib/features/capture/application/capture_service.dart`; `lib/features/ledger/domain/transfers.dart` and `lib/features/ledger/data/draft_repository.dart` (`TransferPayload.entrySource`) | `test/data/capture_service_test.dart` |
| T013/T015 carry-overs | `lib/features/recovery/data/backup_history_store.dart` (new), `lib/features/recovery/application/backup_service.dart` (attachments flag), `lib/features/recovery/data/restore_swap.dart` (provenance row, clock) | `test/data/restore_capture_test.dart` (new); `test/data/restore_roundtrip_test.dart`, `test/data/restore_planning_test.dart`, `test/platform/restore_swap_test.dart`, `test/support/recovery_harness.dart` (adapted) |

## Commands and results

Run from `apps/mobile` with the vendored Flutter 3.47.7 on `PATH`.

| Command | Result |
|---|---|
| `dart run build_runner build --delete-conflicting-outputs` | `ledger_database.g.dart` regenerated, never hand-edited; a second run leaves it byte-identical |
| `flutter test test/data/capture_repository_test.dart`, `test/data/capture_service_test.dart` before their implementation | both failed to load (missing `capture_repository.dart`, `capture_service.dart`) |
| `flutter test test/data/migrations_capture_test.dart` | 21/21 passed |
| `flutter test test/data/capture_repository_test.dart` | 13/13 passed |
| `flutter test test/data/capture_service_test.dart` | 27/27 passed |
| `flutter test test/data/restore_capture_test.dart` | 4/4 passed |
| `flutter test test/data/migrations_planning_test.dart` (004, adapted) | 19/19 passed |
| Recovery suites (`restore_roundtrip` 6, `restore_swap` 33, `restore_planning` 4, `backup_service` 13, `restore_validation` 42, `deletion_subdirectories` 12) | 110/110 passed |
| `flutter test` (full host suite) | **1450/1450 passed** (1385 before + 65 new) |
| `flutter analyze` | No issues found |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | 0 changed |

Test order: the T008 and T009 suites were written first and failed to load. The T003 suite was written right after the schema code in the same session, so it has no recorded red run. The schema change itself first broke 6 tests of the 004 suite, which hard-coded v2 as the current schema; they were adapted as described below.

**Mutation checks,** each reverted afterwards:

- skipping the `foreign_key_check` refusal during the upgrade makes "a step that would leave a dangling reference is refused before commit" fail;
- treating a ledger `conflict` as pending makes the service's conflict test fail.

A first full run had one failure: the 004 SIGKILL test at `planning:afterCommitBeforeAck`, "child never reached" the point within its 5-minute start timeout. That run overlapped other `flutter test` and `build_runner` processes, a known load flake noted in 004. The next full run passed.

## T003 — schema v3

**Real v2 fixture** (`test/fixtures/schema_v2_fixture.dart`). It holds the exact `sqlite_master` DDL of a fresh database created by the v2 code at `c689e25`: 38 tables, 4 indexes and 78 triggers, captured on 2026-10-18. The capture is replayed into a new encrypted file. The fixture then seeds every v2 table:

- the v1 fixture's 002 rows, through the 002 code path;
- an FX-03-shaped account;
- planning commands of every single-transaction kind, through `PlanningRepository` and the 004 planner: prices, a replacement and a retirement, a start assertion and its withdrawal, a saved estimate, a payment that is revised and voided, an allocation and its withdrawal, a revised estimate itemising a receipt, and its withdrawal.

Two checks tie the fixture to the code. Its DDL equals what the real planning step makes of the v1 fixture. The current code creates every v2 object byte for byte, except the two rebuilt tables, which differ only by the widened CHECK.

**Fresh creation:**

- `user_version` is 3, and `dataset_meta.schema_version` is 3.
- Exactly the v2 objects plus 10 capture tables and 12 capture triggers exist.
- All 48 tables are STRICT, and `integrity_check` and `foreign_key_check` are clean.

**Upgrade v2 → v3:**

- **Rows:** every v2 row of every v2 table is unchanged, in rowid order, including the rebuilt tables. Only `dataset_meta.schema_version` changes, and the ledger and planning revisions stay.
- **Objects:** all 78 triggers and 4 indexes keep their exact SQL, including the 002 and 004 triggers that read `operation_revisions`. The only change to the rebuilt tables is the widened CHECK.
- **Equivalence:** the upgraded schema equals a fresh v3 schema, and reopening does not repeat the step.
- **Use after upgrade:** the 002 ledger posts an `EntrySource.slip` entry, which is stored as `slip` and decoded back, and a 004 planning command commits.
- **Refusal:** a v2 build refuses the v3 file (`schemaTooNew`).

**Upgrade v1 → v3** runs both steps. Every v1 row is unchanged, and the result equals a fresh v3 schema.

**Failure injection:** a failure inside the `operation_revisions` rebuild, and a failure after the whole step, each roll back to an openable v2 with exactly the v2 DDL and rows. A later normal open upgrades the file. A step that leaves a dangling reference is refused with `integrityFailure` and also leaves v2. This shows that the referential check replaces enforcement during the upgrade.

**Constraints and triggers** (`capture constraints and triggers` group):

- **Attachments:** the media-type allowlist, the 1 B–15 MiB size, a `length(bytes)` that matches the size, and a unique, lowercase-hex digest.
- **Items:** `confirming` ⇔ both pending columns; `posted` ⇔ an existing operation; a fingerprint ⇔ an attachment; OCR text only when recognized.
- **Fields:** `notRead` has no value and no source text; `read` needs a value; `ambiguous` needs a non-empty JSON array; `userCorrected` keeps the original; a balance-like field name is rejected.
- **Item triggers:** `row_version` advances by exactly one per update; a posted item is final; a `confirming` item cannot be deleted; a posted item can be deleted only once its operation is voided.
- **Other triggers:** a duplicate decision is made once. Links, backup history, export history and provenance are append-only. A linked attachment cannot be deleted. `payment_attachments` needs an existing payment and attachment.
- **`beforeOpen`:** it fails closed for each of the 12 capture triggers removed one at a time (`integrityFailure`).

## T008 — capture repository

| Criterion | Evidence (`capture_repository_test.dart`) |
|---|---|
| The import transaction is atomic | A failure injected after the attachment insert (`CaptureFaultPoint.afterAttachment`) leaves every capture table empty, and the queue stays usable. |
| Exact-duplicate lookup writes nothing | A byte-identical reimport returns the existing item with counts unchanged, also after dismissal. A single changed byte imports a new item. |
| Size cap and media-type allowlist refuse before any write | 15 MiB + 1, empty bytes, `image/gif`, `IMAGE/JPEG`, `application/pdf` and an empty type are refused with every table empty. Exactly 15 MiB is accepted. |
| Field and flag persistence | `read`, `ambiguous` (candidates and source text), `userCorrected` (original kept) and `userEntered` round-trip, as do OCR engine, text, template and version. A `probableOperation` flag round-trips, and its `confirmedDistinct` decision persists. A stale row version is refused and writes nothing. |
| Dismissal keeps the fingerprint; deletion removes item, fields, flags, fingerprint and the unlinked attachment | Deleting item A removes its fields, its flags and item B's flag naming A, plus its attachment. The same bytes then import as a new item. |
| Deletion rules (T005 decisions) | A `confirming` item → `invalidTransition`. A posted item with an active operation → `postedOperationActive`. After the 002 void it is deleted, and the `capture_links` row and the linked attachment stay; a reimport reuses that attachment. |
| The probable-duplicate query covers candidates and active operations | Against an active expense, a voided income and a candidate, it returns exactly the operation's `amountDate` flag and the candidate's `amountDate` and `reference` flags. Voided operations are never facts. |
| No OCR marker in the DB file | Byte search of the closed file finds neither the OCR nor the reference marker, with a positive control. |
| Codes only | Results and `CaptureWriteRejected` print codes. SQL errors are replaced by `CaptureWriteRejected(refused)`. |

## T009 — capture service

| Criterion | Evidence (`capture_service_test.dart`) |
|---|---|
| Import → OCR → review → confirm posts one operation with `EntrySource.slip` and a capture link; balances unchanged before confirm | After import, recognition and an edit, the ledger revision and the cash balance are unchanged, and incomplete choices persist nothing. Confirming posts one revision with `entry_source: slip`, the slip's date text `15 มี.ค. 69` and `buddhistEra`. The balance moves by −1,250.00 THB, and one link names the operation and the attachment. A second confirm posts nothing. |
| Failure before submit, after the ledger commit, after the settle: relaunch yields exactly one operation and a posted item | A crash at `confirmingPersisted`, `ledgerCommitted` or `settled`, then a relaunch and `recoverOnLaunch`, gives one slip revision, one link and a posted item each time. A second recovery does nothing. Storage closing during submission returns `CapturePending`, and the next launch posts once. |
| `validationError`/`needsReview`/`conflict` return the item to review with the command cleared | Unknown account → `validationFailed`. The 2069 date reading → `needsReview` (future date). Another commit before the recovered resubmission → `conflict`. Each leaves `awaitingReview`, both pending columns null, and no slip revision or link. The item then posts with corrected choices. |
| Termination between import and OCR leaves `notRun`; "Read again" works | A crash at `imported` leaves a `notRun` item with every field `notRead`, and OCR was never called. After relaunch, "Read again" recognizes the stored bytes. On recognized text it re-parses without calling the engine. |
| Every port outcome leaves manual entry available | All 7 image-source outcomes give `CaptureImportNoImage` with `manualEntryAvailable`, and `createManual` works. All 3 OCR failures store the status with every field `notRead`, and the fields stay editable. `ManualEntryOcr` gives `unavailable`. An off-device OCR port is refused at construction. A locked dataset reports unavailable. |
| `capture_tmp/` is swept at launch | A file in `capture_tmp/` is gone after a relaunch. This is the existing bootstrap sweep (T016), checked here end to end. |
| Logs and exceptions carry no OCR text or amounts | A full flow runs in a zone that captures `print`: nothing is printed. No result or error text contains the reference, the amount (`1250`, `1,250`), the Thai month or the balance. |
| Duplicate gate (`needsDuplicateDecision`) | An existing 1,250.00 expense the next day flags the slip. Confirm returns `CaptureDuplicateDecisionRequired` and posts nothing. After `confirmedDistinct` it posts. |
| Exact reimport and deletion | Re-picking the same bytes reopens the item without OCR. Dismiss, delete and the posted-item refusal go through the service. |

## T013/T015 carry-overs

`test/data/restore_capture_test.dart`:

- **v3 dataset with capture rows.** The seed adds a posted slip, a dismissed item, a manual item and an earlier backup.
  - **Manifest:** `attachments` 2, `capture_items` 3, `templates` 1, and every count equals the table's rows.
  - **Header:** the attachments flag (bit 0) is set.
  - **Restore:** after a later import, the restore gives every table equal except `dataset_meta` and `restore_provenance`. The attachment blobs are byte-identical, and all 12 capture triggers keep their SQL.
  - **Inbox after restore:** the posted slip is still posted, the dismissed bytes still reopen their item, and a new matching slip hits the duplicate gate.
- **`backup_history`.** `LedgerBackupHistoryLog` writes one row per backup outcome: kind, outcome code, container and schema versions, ledger revision, instants and the outbox name. It contains no path and no passphrase. The earlier backup's row travels inside the later backup.
- **`restore_provenance`.** One row per completed restore holds the restore ID, the restore time, and the backup's origin dataset, creation time, container version and schema version. A restored dataset backed up and restored elsewhere has two rows.
- **v2 backup into the v3 build.** The real v2 fixture is adopted into a v2-plan installation and backed up: `schema_version` 2, `policy_ids` present, no capture count keys. Restored into this build, it migrates to v3:
  - every v2 table equals the source, with planning rows included;
  - all 78 v2 triggers keep their SQL, and the trigger set equals `schemaTriggersFor(3)`;
  - the capture tables are empty, and provenance says `source_schema_version: 2`;
  - a slip posts.

Existing round-trip comparisons (`restore_roundtrip_test`, `restore_planning_test`, `restore_swap_test`) now also exclude `restore_provenance`, the documented restore difference. `restore_roundtrip_test` asserts the row's restore ID, origin, schema version and container version.

## Decisions and deviations (recorded for review)

1. **Upgrades run with foreign-key enforcement off.** SQLite's table rebuild cannot run with enforcement on, and the pragma is a no-op inside a transaction. `onUpgrade` therefore switches enforcement off before the upgrade transaction and runs `PRAGMA foreign_key_check` before commit; any row fails the upgrade with `integrityFailure` and rolls back. It switches enforcement on again in `finally`, and `beforeOpen` checks it. This applies to every step, the 004 step included.
2. **The rebuild uses Drift's `alterTable`.** It creates a copy table, copies every row by column name, drops the original, renames with `legacy_alter_table` and re-creates the table's own indexes and triggers from their stored SQL. Triggers on other tables that read `operation_revisions` are not touched.
3. **Settings keys are camelCase** (`backupReminderLastVerifiedAt`, `captureDiscoveryEnabled`), matching the existing keys, rather than the data model's snake_case. `LocalSetting` is unchanged until a consumer exists (T017, D-08).
4. **Additions beyond the data model:**
   - `capture_items`: `(attachment_id IS NULL) = (fingerprint IS NULL)`, and OCR text and template only when recognized.
   - `capture_duplicate_flags`: PK `(item_id, position)`, because STRICT forbids NULL key columns.
   - `capture_links`: PK `capture_item_id` with **no** foreign key, because the link outlives a deleted item as audit.
   - `restore_provenance`: a `restore_id` PK.
   - `backup_history.outcome`: limited to letter-only codes. `outbox_name` must look like `izakat-backup-*.izkbak`.
   - `export_history.kind`: reserves `pdfSummary`, `pdfHistory` and `pdfPayments`.
   - The 12 capture triggers listed in `captureSchemaTriggers`.
5. **`capture_fields` holds all seven fields per item,** `notRead` included, so an item's field set is explicit.
6. **The pending command snapshot** is JSON `{format: 1, expectedRevision, payload}` with the 002 draft payload codec, so the canonical digest is preserved and a resubmission is recognized by its receipt. If a snapshot cannot be decoded, the item settles only from an existing receipt and otherwise stays `confirming`.
7. **`TransferPayload.entrySource`** (default `manual`) lets an own-account transfer slip post as `slip`. It enters the canonical fields and the draft JSON only when not `manual`, so every existing transfer keeps its digest.
8. **Flags are recomputed** after recognition, every edit and at confirmation. A decision is carried to the recomputed flag with the same counterpart and rule. Confirmation stores changed flags and refuses while any flag is open.
9. **Test-only older plans** (v1 or v2 targets) create the two rebuilt tables with their v3 CHECK. Exact older schemas come from the captured fixtures. The 004 suite runs its v1 → v2 tests under the v2 plan and checks them against the captured v2 DDL.
10. **Not wired yet.** `BackupService` is constructed with `LedgerBackupHistoryLog` only in tests; production wiring is T017. `CaptureService` is wired with the UI (T010). No `restore`/`restoreSource` history kind is written; provenance records restores. `operation_attachments` and `payment_attachments` have no writer yet (manual-entry slips; 004 payment receipts).
11. **The service exports** the repository result types it returns (`CaptureRecord`, `CaptureDeleteResult`, …) so callers need not import the data layer.

## Not covered (open)

- Emulator runs of the capture stories with force-stop during confirmation (T011, deferred) and of backup and restore (T018, deferred).
- The inbox and review screens (T010) and the backup/restore screens (T017), including production wiring of `CaptureService` (launch recovery before the inbox shows) and of `LedgerBackupHistoryLog`.
- Writers for `operation_attachments`, `payment_attachments` and `export_history` (T010, 004 UI, T021).
