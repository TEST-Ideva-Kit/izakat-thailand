# T016–T021 encrypted persistence and service contracts: evidence

**Recorded:** 2026-10-11
**Scope:** `apps/mobile` Phase 3 (schema, migrations, repository, queries, projection publication, service contracts, drafts, storage lifecycle, recovery and deletion integration, crash and concurrency evidence), synthetic data only. Nothing was committed. No `tasks.md` checkbox was changed.

**Gate note:** The formal DAG makes T016 onward depend on the still-open T005 device gate (no physical devices). The user instructed implementing ahead of that gate. Until T005 closes, these results close no Phase 3 task. All device evidence below comes from one Android **emulator**, not a physical device, and nothing ran on iOS.

## Toolchain

Flutter 3.47.7 / Dart 3.13.5 (vendored `.tooling/flutter`), Drift 2.34.0, drift_dev 2.34.0, build_runner 2.14.1, sqlite3 3.7.0 with the `sqlite3mc` build hook (SQLite 3.53.4 / SQLite3MultipleCiphers on the host). No package was added or changed. Generated code: `dart run build_runner build --delete-conflicting-outputs` (`lib/features/ledger/data/ledger_database.g.dart`, not hand-edited; it is format-stable under `dart format`).

## Files

| Task | Production | Tests |
| --- | --- | --- |
| T016 | `lib/features/ledger/data/ledger_database.dart` (+ generated `.g.dart`), `lib/features/ledger/data/migrations.dart` | `test/data/migrations_test.dart` |
| T017 | `lib/features/ledger/data/ledger_repository.dart`, `lib/features/ledger/data/ledger_mapping.dart` (row ↔ domain mapping, split out for size) | `test/data/transaction_test.dart` |
| T018 | `lib/features/ledger/data/ledger_queries.dart`, `lib/features/ledger/data/projection_runner.dart` | `test/data/queries_test.dart` |
| T019 | `lib/features/ledger/application/ledger_service.dart`, `lib/features/ledger/application/ports.dart`, `lib/features/ledger/data/draft_repository.dart`; additive `EntryDraft.restore` in `lib/features/ledger/domain/templates.dart` | `test/data/service_contract_test.dart` |
| T020 | `lib/app/storage_lifecycle.dart`, `lib/platform/dataset_deletion.dart` (plus the security-review fixes listed in `storage-spike.md`) | `test/data/recovery_test.dart`, `test/support/lifecycle_scenarios.dart`, `integration_test/dataset_deletion_test.dart` |
| T021 | — | `integration_test/ledger_fault_injection_test.dart`, `test/data/crash_recovery_test.dart` (host process kill), `test/support/crash_child.dart`, `test/support/crash_scenarios.dart` |

Shared harness: `test/support/ledger_harness.dart` (real encrypted temp databases through the production opener).

## Commands and results

| # | Command (from `apps/mobile`) | Where | Result |
| --- | --- | --- | --- |
| 1 | `dart run build_runner build --delete-conflicting-outputs` | macOS host | Success; no drift_dev warnings |
| 2 | `flutter analyze` | macOS host | No issues found |
| 3 | `flutter test` (whole package) | macOS host | **435 passed, 0 failed** (was 320 before this work; `test/domain` still 214/214) |
| 4 | `flutter test integration_test -d emulator-5554` | Android emulator `Pixel_Fold` AVD (`sdk_gphone64_arm64`, Android 16 / API 36, build `BE2A.250530.026.D1`), debug | 54 passed, 1 failed: a test-harness bug in the T021 file (`tearDown` read an uninitialized `late` directory in the build-mode test). Fixed; no production change. |
| 5 | `flutter test integration_test/ledger_fault_injection_test.dart -d emulator-5554` | Same emulator, debug, after the fix | 17 passed, 0 failed |
| 6 | `flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/<file>.dart -d emulator-5554` for `ledger_fault_injection_test`, `dataset_deletion_test`, `encrypted_storage_test`, `privacy_storage_test` | Same emulator, profile (AOT, asserts off) | See "Profile runs" below |
| 7 | `adb logcat -d` after the profile runs, searched for synthetic markers, `hexkey`, `PRAGMA`, key-alias prefix | Same emulator | See "Profile runs" below |
| 8 | `flutter build ios --release --no-codesign` | macOS host | Success (16.4 MB; Frameworks `App`, `Flutter`, `objective_c`, `sqlite3mc`). Compiles the new `AppDelegate.swift` channel; nothing ran on iOS. |
| 9 | `flutter build apk --release` | macOS host | Success (50.6 MB) |

New host tests by file: migrations 17, transaction 32, queries 12, service contract 10, recovery 11, crash recovery 18 (plus the security-review regressions in `storage-spike.md`).

Device tests by file (debug): `dataset_deletion_test` 25 (build mode + 13 T005 scenarios, including the new orphan-key scenario, + 11 T020 lifecycle scenarios over real tables and drafts), `ledger_fault_injection_test` 17, `encrypted_storage_test` 10, `privacy_storage_test` 3.

## T016 — schema and migrations

- **Tables:** every data-model table exists in the encrypted file: `dataset_meta`, `accounts`, `account_revisions`, `operations`, `operation_revisions`, `movements`, `transfer_details`, `observations`, `observation_coverage`, `ownership_evidence`, `selection_revisions`, `aggregation_groups` (+ `aggregation_members`), `aggregation_revisions`, `fx_evidence`, `categories`, `templates`, `drafts`, `command_receipts` (+ `receipt_operations`), `balance_projection`, `review_items`, `settings`. All are `STRICT`.
- **Constraints:** CHECKs mirror the domain enums and sign rules (for example an expense movement is negative, a fee negative, an opening non-negative, a transfer never same-account); unique receipt `command_id`, unique `resulting_revision`, unique `(operation_id, revision)` and `(command_id, operation_id)`; foreign keys on every reference, several `DEFERRABLE INITIALLY DEFERRED` so a revision cannot commit without its receipt. Triggers make history append-only: no UPDATE/DELETE on revisions, movements, evidence or receipts, and — added after the Phase 3 review — no new child row (movement, transfer details, observation, coverage, ownership evidence, aggregation member) once its revision's command has a receipt. They forbid deleting accounts and operations, keep `current_revision` pointers on the latest revision, require an account row to equal its current account revision field by field (also added after the review; before it, `UPDATE accounts SET name/archived` without a new revision was accepted), and tie every ledger-revision bump to exactly one receipt (`+1` only). The snapshot loader also cross-checks every account row against its current revision row. `PRAGMA foreign_keys` is enabled and verified on every open, and `foreign_key_check` must be empty.
- **No duplicate opening balance:** `accounts` has no opening or balance column (test asserts it); openings are operations.
- **Identity binding:** `dataset_meta` stores the marker's dataset ID and generation; a database of another dataset or generation does not open (`identityMismatch`).
- **Migrations:** creation and each upgrade run in one transaction that also sets `PRAGMA user_version`. Tested: fresh creation; interrupted creation rolls back and is retry-safe; foreign schema content at version 0 is refused, never overwritten; a **test-only** v1→v2 step that fails midway rolls back (v1 schema, version and rows intact; reopen at v1 works); a later successful upgrade keeps every row and is not repeated; a missing step fails closed; a newer schema is refused by an older build (no downgrade). There is no destructive fallback anywhere.
- **First-schema limitation:** version 1 is the first schema, so no real prior-version database exists. The upgrade evidence uses an explicit test-only step. Any future shipped upgrade must be tested against databases created by the real previous release.
- **Mutation check:** removing the transaction around the upgrade steps made the three rollback tests fail; restored.

## T017 — serialized atomic submissions and receipts

Write path, one transaction: receipt lookup → expected-revision check → planner on the confirmed snapshot (inside the transaction) → revisions with all legs/fees (plus account, selection, aggregation, FX and ownership rows) → projection invalidation → draft removal (if named) → receipt → revision bump. Results and the commit notification are produced only after COMMIT. All database access runs on one serial queue; `quiesce()` refuses new work and waits for the in-flight transaction.

Tested on real encrypted files: identical retry returns the saved receipt even two revisions later; reused ID with changed payload → `conflict(commandIdReused)`; stale new command → `conflict(staleRevision)`; rejected plans write nothing; identical content under new IDs stays distinct; transfer + fee, edit, void and full-sale bundles commit together with intact audit trails; every stored field round-trips. In-process failure at each of the five fault points for insert/edit/void (15 cases) leaves the tables byte-identical (or, for after-commit-before-ACK, committed with the notification emitted) and a same-ID retry with the old expected revision commits once / returns the receipt. 12 concurrent submitters serialize into contiguous revisions; 6 concurrent identical retries commit once; 5 concurrent new commands at one revision → one commit, four stale. No success and no notification is visible while the transaction is open. Projections go stale only on commit; drafts are removed only when their command commits.

**Mutation checks** (each restored): checking the revision before the receipt → 17 failures; emitting the commit notification before COMMIT → failures in the after-receipt fault cases; skipping invalidation → 2 failures; publishing without the input-revision check → 2 failures. **Not detected:** removing the app-level serial queue — Drift's own transaction lock still serializes transactions on the single connection, so atomicity and ordering held. The queue remains as the quiesce point for the lifecycle.

## T018 — revision-bound queries and projection publication

- History: filters by date range, account (movements, observation account, transfer endpoints), type, category and voided; stable display order (date, known instant, operation ID) via a stored display key that mirrors `compareOperationsForDisplay`; keyset pagination. A cursor is bound to its ledger revision and filter: after a commit (or a filter change) the next page is `HistoryRevisionChanged`, and a refresh starts at the new revision.
- As-of balances follow effective dates; before an opening the balance is unknown, never zero.
- Overview: per-currency wealth and selected subtotals from one snapshot; missing exact-date FX gives `IncompleteReportingTotal` (currencies kept apart, no carry-forward to the next day); an account without an opening and an untracked endpoint flag wealth incomplete.
- Projection runner: last-known totals stay readable marked `pending` with their old revision until the replay lands; a replay raced by a newer commit is discarded (`discardedStale = 1`) and rebuilt; published rows always carry one input revision equal to the current revision; cancelling every listener does not cancel a committed replay; closing clears the cached view.
- **Not covered:** a *stored* unresolved-coverage state through the service (admission blocks creating one; the domain covers it). Replay recomputes full history; no 10,000-operation timing (T038).

## T019 — service contracts and encrypted drafts

`LedgerService` implements `submit`, `saveDraft`, `loadDraft`/`drafts`, `submitDraft`, `loadEntry` (active revision + audit trail), `watchOverview`, `queryHistory`, `previewCorrection` and `currentRevision`, with injected `Clock`, `IdGenerator` and `CurrencyRegistry`; the `KeyStore` is injected into the storage lifecycle that provides the session (`LedgerStoreAccess`). Application payloads cover account create/update/archive (currency immutable after the first operation), dated selections, ownership-derived openings (evidence stored), aggregation groups and representation switches (reconciliation required).

Tested through the same boundary the UI uses: contracts end to end (169,000 → 468,800 THB synthetic flow, income/expense totals); preview is not a write and is revalidated on submit (an intervening commit → `conflict(staleRevision)`, reload → submit); future dates stay drafts; drafts change no revision; an injected storage failure and a locked/closed session both return `storageUnavailable` and keep the persisted draft; after close/reopen the draft is restored with the same command ID, commits once, is removed in the commit transaction, and a retry returns the original receipt; pasted ambiguous date text keeps the draft unsubmittable; every domain payload round-trips through the draft codec with an identical digest; settings are allowlisted and stored in the encrypted database.

**Decision:** `EntryDraft.restore` was added to `domain/templates.dart` (additive; no existing API or test changed) because the private constructor made exact draft restoration impossible.

## T020 — lifecycle, unavailable recovery and confirmed deletion

`StorageLifecycle` (ChangeNotifier, implements `LedgerStoreAccess`) extends the spike state machine to the real tables: open runs schema checks/migrations; background withdraws the session first (new submissions refused), lets the in-flight transaction commit or roll back, closes the database and drops cached views; foreground re-checks the key and reopens. Deletion and resets hold the bootstrap lock (see the security fixes).

Host (fake key store) and emulator (platform secure storage), same 11 scenarios: background settles an in-flight write, refuses a new one, and reopens with data and drafts intact; cached views dropped; absent key, wrong key and a corrupted page stay unavailable with byte-identical files, the service refuses everything and the overview errors (never empty, never zero); a `chmod 000` I/O failure is unavailable and recovers; a failed migration stays unavailable and keeps the old schema; confirmed deletion removes tables, drafts, journal/WAL/SHM/super-journal files and the key (absence verified); deleting an open dataset quiesces it first; an unavailable dataset is reset without decrypting, a stale token then fails closed and the replacement is untouched; an interrupted deletion resumes before any open or create; orphan keys reset only by explicit confirmation; the synthetic note marker is absent from every dataset file.

**Not claimed:** heap zeroization; flash erasure (files are unlinked and keys deleted through platform APIs). `PrivacyCover` is wired in `lib/app/app.dart` (T022, by another agent) with `onBackground`/`onForeground` bound to `StorageLifecycle.background`/`foreground`; its app-level evidence belongs to T022.

## T021 — crash and concurrency evidence

- **Host, real process death:** for insert, edit and void at each of the five fault points, a separate Dart process (`dart run test/support/crash_child.dart`) opens the encrypted file with the production cipher configuration (it prints its own `PRAGMA cipher`, asserted to be `chacha20`) and a 1-page cache so dirty pages spill into the main file before COMMIT, submits, prints `AT:<point>` and parks; the test sends **SIGKILL**. The file is reopened through the production opener (cipher guard, key, `quick_check`), `integrity_check` is `ok`, `foreign_key_check` is empty, and the full table dump equals exactly the old state (killed before COMMIT) or exactly the new state produced by a clean apply on a copy (killed after COMMIT, before ACK). A same-ID retry with the old expected revision then commits once or returns the saved receipt, ending at the clean new state; a second retry returns the receipt; a changed payload under the ID conflicts. For every point after the first write the main file bytes differ from the pre-kill copy before reopen, so the old-state result proves a real journal rollback (before the review fix the kill left the main file untouched and this was not proven). A kill at after-receipt-before-commit leaves a hot `ledger.db-journal`, which reopening rolls back. Identical content under a new ID after recovery stays a distinct operation. 18/18 passed (about 1 minute).
- **Device (emulator), in-process:** the same 15 scenarios with the hook throwing at each point, then close and reopen through the production opener and retry; plus concurrency (6 identical retries → one commit; 8 concurrent submitters → contiguous revisions; identical content under new IDs distinct). 17/17 in debug; profile below.
- **Migration/recovery suites:** passing on host and emulator (rows 3–6).

**Limits:** process kill on the macOS host only; on a device the failure is an exception plus close/reopen, not process death. SIGKILL keeps the OS page cache, so this is not power-loss evidence. The child receives the synthetic test key as a command-line argument (test only). Default rollback-journal mode only (no WAL).

## Profile runs

All on the emulator above, profile builds (AOT, asserts off), after the last production-code edit:

| Target | Result | Build-mode line |
| --- | --- | --- |
| `integration_test/ledger_fault_injection_test.dart` | All passed (`+18` including teardown) | `T021 mode=profile` |
| `integration_test/dataset_deletion_test.dart` (T005 + T020 lifecycle) | All passed (`+26`) | `T005 mode=profile` |
| `integration_test/encrypted_storage_test.dart` (T003) | All passed (`+11`) | `T003 mode=profile` |
| `integration_test/privacy_storage_test.dart` (T004) | All passed (`+4`) | `T004 mode=profile` |

Logcat (16 MiB buffer, cleared before the four runs, 6,801 lines; all four `mode=profile` lines present, so the buffer covered the runs): 0 matches for `SYNTHETIC-T003/T004/T005/T020`, the synthetic account names and note, `hexkey`, `PRAGMA`, `INSERT INTO`, `payload_digest`, `izakat.dataset.key`, `synthetic_probe` and the T021 dataset ID. The only exception lines are Android `system_server` `Bundle` cast warnings unrelated to the app. Debug `flutter test` runs log over the VM service, not logcat, so they are not log evidence.

## What remains unproven

- Physical devices (Pixel 6a / Android 14, iPhone 11 / iOS 17), minimum OS (API 24, iOS 15), any iOS runtime, release-mode device runs (`flutter drive` cannot attach to release).
- Device process death or power loss mid-transaction; WAL mode.
- Performance at 10,000 operations (`quick_check` on every open, full replay per rebuild): T038.
- A real prior-release database for migration testing (none exists yet).
- Template dismissal tracking and category/template CRUD (tables exist; no service commands yet — T026); revisions reference category and template IDs without foreign keys for that reason.
- Standalone user-supplied FX evidence commands (only rates supplied with transfers and rates implied by transfers feed reporting) — T029 needs a dedicated command.
- Ownership changes after an opening (adjustment planner) are not implemented in the service; ownership evidence is supported for openings only.
- Posting the movement for an explained aggregation-switch adjustment is not automated; the reconciliation is recorded.

## Design decisions made where the documents left room

1. Planning runs inside the write transaction against a snapshot read in that transaction, so validation and commit see the same confirmed state.
2. Every command (including account, selection and aggregation commands) advances the ledger revision and gets a receipt; non-operation receipts have no operation IDs.
3. Fault hooks are a constructor parameter of `LedgerRepository`; production passes none.
4. The draft for a command is deleted inside the commit transaction (`clearDraftId`), so a failed submission always keeps its draft.
5. Projection rows are a rebuildable cache per as-of date (kept, as listed in the data model); publication replaces only that date's rows atomically under an input-revision check, commits mark affected accounts' rows (and all review items) stale, and `LedgerQueries.publishedProjection(asOf)` reads them back with their input revision and stale flag. No screen uses the reader yet (candidate for fast cold-start rendering, T024/T038).
6. Coverage rows record the covered operation's revision at write time (`pinned_revision`) when it existed; IDs of not-yet-posted commands stay allowed (domain decision 2).
7. Money is stored as int64 minor units plus `CODE:digits:registryVersion`; rationals as lowest-terms decimal text; instants as UTC microseconds. Decoding fails closed (`LedgerDataCorrupt`), never defaults.
8. Only domain payloads are draftable as complete commands; account/selection/aggregation forms are retried from the UI.

## Phase 3 review fixes

**Recorded:** 2026-10-11. An independent review of T016–T021 returned REQUEST_CHANGES. Each item got a test first; the failure was seen before the fix (by running the reviewer's probe, a missing-API compile failure, or by temporarily reverting the fix), then the fix made it pass.

| # | Finding | Fix | Test (failure seen first) |
| --- | --- | --- | --- |
| 1 (HIGH) | `PrivacyCover`: background → resume → background → resume while the first foreground pass was still running left the cover up forever (probe: `fgCalls=1 content=0 cover=1`). | When a foreground pass finishes and the app was backgrounded again meanwhile, its result is discarded; if the app is resumed, a fresh pass runs. | `privacy_cover_test.dart` "re-backgrounding during a foreground pass still reveals" (failed: 1 call instead of 2). Probe now prints `fgCalls=2 content=1 cover=0`. |
| 2 (HIGH) | A refused deletion of an open dataset (identity conflict, or storage failing before the quiesce step) set the phase to `closed` while the session stayed set, so `start()`/`foreground()` short-circuited forever (probe confirmed). | `StorageLifecycle._refresh` reports `open` with its identity while a session is still attached. | Lifecycle scenario "a refused deletion keeps the open dataset usable" (host + emulator). |
| 3 (MEDIUM) | Append-only triggers allowed new child rows inside a committed revision and account-row changes without a new account revision; the snapshot decoded both (probe: `ALLOWED`, `ALLOWED`, `bank name=Tampered`). | v1 schema (not shipped) gains `*_sealed` BEFORE INSERT triggers on `movements`, `transfer_details`, `observations`, `observation_coverage`, `ownership_evidence` (revision's command already has a receipt) and `aggregation_members` (group's command has a receipt); `accounts_pointer_*` now require the row to equal its current revision field by field; `_loadSnapshot` cross-checks accounts against their current revision row. | `transaction_test.dart` "a committed revision accepts no new child rows", "account state cannot change without a new account revision", "the snapshot cross-checks accounts against their revision row" (trigger dropped to simulate tampering); `migrations_test.dart` aggregation-member test. The T016 wording above was corrected. |
| 4 (MEDIUM) | The SIGKILL test never dirtied the main file: the page cache held every change until COMMIT, so "old state survives" did not prove a rollback. | The child sets `PRAGMA cache_size = 1`; the test asserts the main file bytes differ from the pre-kill copy for every point after the first write. | With the old child, `insert: killed at afterReceiptBeforeCommit` failed the new assertion (file unchanged); with the fix all 15 kill cases pass. |
| 5 (MEDIUM) | Corruption or an I/O failure found after open never reached the lifecycle: `submit` returned `storageUnavailable` forever, the projection runner stopped silently and `queryHistory` threw a raw exception. | `classifyStorageError` maps `LedgerDataCorrupt` and SQLite CORRUPT/NOTADB/IOERR/FULL/CANTOPEN/PERM/READONLY (also through Drift's remote and wrapper exceptions) to a sanitized `LedgerStorageFailure`. The repository then fails closed and calls `onFatal` once; `StorageLifecycle` detaches and sets `unavailable` (`databaseCorrupt` or `ioFailure`), never repairing or recreating. The runner forwards a typed `LedgerStorageFailure` error to listeners; `queryHistory` returns `HistoryUnavailable`; other service reads raise `LedgerStoreUnavailable` with no error text. | Lifecycle scenario "corruption found after open makes the dataset unavailable" (failed with the wiring removed: phase stayed `open`); `queries_test.dart` "a failed rebuild is reported to listeners as a typed error". |
| 6 (LOW) | One projection runner per query, never evicted. | `LedgerSession.watch` ref-counts listeners; after the last one cancels, the runner finishes any committed replay already running and is then closed and dropped. `watchOverview` uses it. | `service_contract_test.dart` "an overview runner is closed after its last listener leaves" (missing API before). |
| 7 (LOW) | `publishProjection` deleted every projection row, runners overwrote each other, and nothing read the rows. | Tables kept (data model lists them); publication replaces only its as-of date; review-item IDs are assigned by SQLite; `LedgerQueries.publishedProjection(asOf)` reads a date back with its input revision and stale flag. Decision recorded in item 5 of the design decisions above. | `transaction_test.dart` "publishing one date keeps another; the reader reports both" (missing API before). |
| 8 (LOW) | `states` replayed the latest state before subscribing, so a state emitted in between was lost. | Each listener gets its own controller that subscribes first, then replays the latest state. | `queries_test.dart` "a listener never misses a state emitted right after it subscribes" (failed with the old `async*` getter). |
| 9 (LOW) | `submitDraft` read the current revision right before submitting, so the expected revision protected nothing. | `submitDraft(draftId, expectedRevision:)` takes the revision the user saw when confirming, as `submit` does; a newer ledger is a conflict and the draft is kept. A crash retry still returns the saved receipt (receipt lookup comes first). | `service_contract_test.dart` "a draft submits against the revision the user saw". |
| 10 (LOW) | The "child uses production cipher" test only asserted a constant. | The child prints its own `PRAGMA cipher`; every kill asserts `CIPHER:chacha20`. | `crash_recovery_test.dart` (all kill cases). |
| Q | `pinned_revision` was written but never read. | Documented as audit-only: replay intentionally re-derives an observation's adjustment from the covered operation's current revision (data model: a correction keeps the target and changes the derived adjustment), and the correction preview reports the change, consistent with domain decision 2. Not decoded. | — |

Results after the fixes: `flutter analyze` clean; `flutter test` 492 passed, 0 failed (this total includes the concurrently developed T022 presentation tests; `test/domain` 214/214). One intermediate full run showed two `test/presentation/app_test.dart` failures while the T022 agent was mid-edit; that file passed (46/46) on rerun and in the final full run. Emulator (same `Pixel_Fold` AVD, Android 16 / API 36), after the fixes: debug `flutter test` of the four integration files 57 passed, 0 failed (the deletion file now includes the two new lifecycle scenarios). Profile `flutter drive` runs all passed: fault injection `+18`, deletion and lifecycle `+28`, encrypted storage `+11`, privacy storage `+4`. A logcat scan (7,529 lines, all four `mode=profile` lines present) found 0 matches for the T003/T004/T005/T020 markers, `hexkey`, `PRAGMA`, `INSERT INTO`, `payload_digest`, the key-alias prefix, the T021 dataset ID, `LedgerDataCorrupt` or `display_key`. The only `Synthetic` matches are Android framework `$$ExternalSyntheticLambda` class names. Still emulator-only; nothing ran on a physical device or on iOS.

## Phase 3 re-review fixes

**Recorded:** 2026-10-11. The re-review verified the ten fixes above and found one blocking regression plus five smaller items. Each got a test first; the failure was seen before the fix (reviewer probe, missing-API compile failure, or temporarily reverting the fix).

| # | Finding | Fix | Test (failure seen first) |
| --- | --- | --- | --- |
| 1 (BLOCKING) | An undecodable draft (unknown review code, newer format version) threw `LedgerDataCorrupt` inside the storage queue; the fatal classifier then made the whole dataset unavailable, repeatedly. | Draft rows are read on the queue and decoded **outside** it. `DraftRepository.lookup` returns `DraftFound`/`DraftMissing`/`DraftUnreadable`; `load` throws a non-fatal `UnreadableDraft`; `list` skips unreadable rows and `unreadableIds` lists them so the UI can offer to discard them; `submitDraft` of an unreadable draft is `validationFailed(draftId)`. Only SQLite CORRUPT/NOTADB/I/O errors and ledger-table decoding failures are fatal. | `service_contract_test.dart` "an undecodable draft is not fatal" (repository stays open, ledger reads and commits work). The reviewer's probe now prints no `FATAL` and reads revision 0. |
| 2 (MEDIUM) | The planner compared re-supplied rate evidence with `!=` (currency equality ignores the registry version); the write step's stricter check then threw `LedgerDataCorrupt`, which became fatal. | The planner uses `sameRateEvidence` and rejects with `FieldError('suppliedRate', invalidLink)`. A write-time mismatch is a non-fatal rolled-back rejection with the same result. | `service_contract_test.dart` "re-supplied rate evidence that differs only in registry version" (with both fixes reverted: `storageUnavailable` instead of `validationFailed`). |
| 3 (NIT) | `LedgerSession.watch` after `close()` created an orphan runner and the listener got nothing. | A closed or failed session emits `LedgerStoreUnavailable` and closes the stream without creating a runner. `LedgerStoreUnavailable` moved to `ports.dart` (re-exported by `ledger_service.dart`). | `service_contract_test.dart` "watching a closed session reports unavailable". |
| 4 (NIT) | Projection rows are keyed by as-of date only. | Kept and documented as last-writer-wins: the published rows (balances, replay issues, wealth issues) depend only on the as-of date and the input revision, never on the reporting currency or cash-flow period, and publication requires the input revision to be current, so same-date runners write identical rows. | `transaction_test.dart` "same-date overviews in other currencies publish identical rows" (passes; it documents the property). |
| 5 (NIT) | After a fatal failure, the next `foreground()`/`start()` reopened and reported `open` until the failing read repeated. | `StorageLifecycle` keeps the fatal status: `start`, `foreground`, `background`, `createDataset` and `resumeInitialization` report it without reopening. New explicit `retryAfterFailure()` clears it and reopens; a completed reset or deletion also clears it. | Lifecycle scenario "a fatal read failure sticks until an explicit retry" (tampering visible only on read; reverted fix: `open`). Host and emulator. |
| 6 (NIT) | An undecodable cached projection row raised `LedgerDataCorrupt` (fatal) for a rebuildable cache. | `publishedProjection` decodes outside the queue; any decode problem or mixed input revisions read as "no published projection". | `transaction_test.dart` "an undecodable cached projection row reads as no projection" (failed before). |
| Docs | PrivacyCover is now wired (T022). | Stale "not wired" statements updated here and in `storage-spike.md`. | — |

Results after the re-review fixes: `dart run build_runner build --delete-conflicting-outputs` succeeds; `flutter analyze` is clean; `flutter test` passed 500 of 500 (the total includes the concurrent T022 presentation tests; `test/domain` 214/214). On the emulator (`Pixel_Fold`, Android 16 / API 36), debug `flutter test` of the four integration files passed 58 of 58 (adds the sticky-failure lifecycle scenario). Profile `flutter drive` runs all passed: fault injection `+18`, deletion and lifecycle `+29`, encrypted storage `+11`, privacy storage `+4`. Logcat (9,015 lines, all four `mode=profile` lines present): 0 matches for the synthetic markers and account names, `hexkey`, `PRAGMA`, `INSERT INTO`, `payload_digest`, the key-alias prefix, the T021 dataset ID, `LedgerDataCorrupt`, `display_key` or `retiredCode`. Still emulator-only; nothing ran on a physical device or on iOS.


## Final-review follow-ups

**Recorded:** 2026-10-11. The Phase 3 final review approved the work and listed two non-blocking follow-ups; both got a failing test first.

| # | Finding | Fix | Test (failure seen first) |
| --- | --- | --- | --- |
| 1 | After a fatal failure, an interrupted deletion set `deletionPending`, but the sticky failure stayed, so `start()`/`foreground()` reported `unavailable(databaseCorrupt)`. | `StorageLifecycle._refresh` clears the sticky failure whenever it sees `deletionPending`; resuming the deletion is what the user must do. | Lifecycle scenario "an interrupted deletion after a fatal failure reports deletionPending" (failed: `unavailable`). |
| 2 | If a draft was saved again between loading it for submission and the commit, the newer draft was deleted with the old content's commit. | `submitDraft` passes the loaded draft's `updatedAtUtc`; the repository deletes the draft inside the commit transaction only when the stored `updated_at_utc` still matches. Otherwise the newer draft is kept and the commit result is still returned. | `service_contract_test.dart` "a draft re-saved during submission survives the commit" (failed: draft deleted). |

Results: `dart run build_runner build --delete-conflicting-outputs` succeeds; `flutter analyze` is clean; `flutter test` passed 502 of 502 (includes the concurrent T022+ presentation tests). One intermediate full run failed only in a temporary `test/presentation/scratch_memory_test.dart` belonging to the UI agent, which was removed before the rerun. The emulator was not rerun for these two host-level changes; the integration files were not modified.

## Service read API and local labels (for Stories 1–5)

**Recorded:** 2026-10-11. The UI no longer needs to reach into the repository. `LedgerService` now offers typed reads bound to one ledger revision, plus writes for local labels. Types are in `application/ledger_views.dart` and `data/draft_repository.dart`; `ledger_service.dart` re-exports the views.

- **Reads** (any failure raises `LedgerStoreUnavailable`, with no error text):
  - `readLedgerView(asOf:)` returns `LedgerView` with:
    - `revision`, `asOf`, `accounts`, `groups`, `account(id)`, `routineAccounts`;
    - per account (`AccountView`): the domain `Account` (type, currency, name, archived, investment subtype and ticker label as user descriptions), `accountRevision`, `hasConfirmedOperation`, the active `opening`/`openingAmount`, `ownership` evidence, `balance` at `asOf`, `selectionHistory`, `governingSelection`, `selectionValue` and `groupId`;
    - per group (`GroupView`): the group, the `active` aggregation revision at `asOf`, and its `history`.
  - `readOperation(id)` returns `OperationView?`: the `active` revision, the audit `history` chain, linked `dependents`, the `transfer`/`observation`/`sale` details and the derived `adjustment`.
  - `readDrafts()` returns `DraftListing` (`drafts` and `unreadableIds`).
  - `listCategories()`, `listTemplates()` (`TemplateListing`: templates with their archived flag, plus `unreadableIds`), `handledOccurrenceIds()`, `dueTemplateOccurrences(through:)` and `readSetting(LocalSetting)`.
- **Local writes** (return `LocalWriteResult`: `saved`, `invalid` or `storageUnavailable`):
  - `saveCategory(id:, name:)` and `archiveCategory(id, archived:)`;
  - `saveTemplate(EntryTemplate)` and `archiveTemplate(id, archived:)`;
  - `dismissOccurrence(occurrenceId)` and `discardDraft(id)`;
  - `writeSetting(LocalSetting, value)`. The keys are the allowlisted enum, and values are validated: language `en`/`th`, a supported currency code, stable-ID account and category IDs.
  - `draftFromOccurrence(occurrenceId)` returns `OccurrenceDraftResult`. It builds the draft with its template and occurrence IDs, saves it and records the occurrence as drafted, in one transaction.
- **Decision (data model: "categories, templates: local labels")**: these writes are outside the ledger revision, like drafts. They are not receipted commands. Each is idempotent by ID, transactional and encrypted. Categories and templates are archived, never deleted.
- **Schema v1 changes (not yet shipped)**:
  - `operation_revisions.category_id` now has a deferred foreign key to `categories`. The service planner rejects a reference to an unknown category with `FieldError('categoryId', invalidLink)`.
  - `drafts.template_id` now has a foreign key to `templates`.
  - New table `template_occurrences` (`drafted`/`dismissed`), so a dismissed or already-posted occurrence is never offered again.
  - The snapshot carries the category IDs. Category writes go through `exclusive()`, which drops the decoded-snapshot cache.
- **Tests:** `test/data/read_api_test.dart` (10 tests), plus a foreign-key schema assertion in `migrations_test.dart`. The fixtures that referenced categories now create them.
- **Results:** `flutter analyze` is clean on every Phase 3 path. `flutter test`: 565 passed, 2 failed. Both failures are the UI agent's in-progress `test/presentation/app_test.dart` scope checks: an ARB string "Nothing is due." and `history_screen.dart`. The UI agent's `date_confirmation.dart` also has analyzer errors (l10n getters not generated yet).

## Service capabilities for Stories 3–5 (T029–T034, T035)

**Recorded:** 2026-10-11. I read T029–T035 against their FRs and ACCs and `contracts/ledger.md`, then compared what those screens and verifications need with what `LedgerService` already provided.

**Already provided:**
- Transfers with fees, a supplied rate and untracked endpoints; resolve, linking and rebase confirmation (`TransferPayload`, `ResolveTransferPayload`).
- Observations with explicit coverage. A blocked observation returns `NeedsReview(unresolvedCoverage, [observationId, movementId])`, which tells the UI which same-day movements to ask about.
- Sales; selection reconfirmation through `priorRevisionId`; corrections, voids and their preview.
- Account rename and archive (`UpdateAccountPayload`, `ArchiveAccountPayload`). Archived accounts stay in `readLedgerView` and in totals; only `routineAccounts` drops them.
- Opening coverage edits (revise with an `OpeningPayload` carrying coverage).
- The per-operation audit chain (`readOperation().history`).
- Unavailable and orphan-key recovery at lifecycle level: `StorageLifecycle.inspect`, `resetUnavailable`, `resetOrphanKeys`, `deleteDataset` and `createDataset`. None of these opens the database.

**Gaps closed now.** All are additive.

- **Dated FX evidence without a transfer (FR-011/012, T029 `fx_editor`).**
  - It is a receipted `RecordFxEvidencePayload` command, `OperationKind.recordFxEvidence`.
  - The rate is user-supplied with a stated source and applies only to its own date.
  - A different active rate for the same pair and date returns `NeedsReview(conflictingFx)`. Re-entering the same rate is `noChange`.
  - `replacesEvidenceId` retires a mistaken standalone record. The record is kept for audit and dropped from reporting; each record can be replaced once.
  - A rate that came with a transfer is changed by revising that transfer.
  - `LedgerView.fxEvidence` returns `FxEvidenceView`: `withTransfer`, `replaces`, `replacedBy`, `usedForReporting`.
  - Schema: `fx_evidence.replaces_id` (unique, self foreign key).
  - **Decision:** this is a ledger command, not a local label. It changes reported totals, so it bumps the ledger revision.
- **Ownership changes after an opening (FR-003, T034).**
  - `OwnershipAdjustmentPayload` (`OperationKind.adjustOwnership`). It can be revised and voided, and it carries optional evidence.
  - A revise whose replacement is a `ConfirmOwnershipPayload` corrects an ownership-derived opening and records the new evidence.
  - `OperationView.ownership` shows the active revision's evidence.
  - Domain rules: `domain.md` decision 19.
- **Explained switch adjustment is now posted (FR-006).**
  - When the adjustment names an account of the newly active representation, the switch command also posts it on the switch date. It is a reconciliation adjustment, not cash flow, in the same transaction. It cannot be corrected on its own.
  - The time zone comes from the service clock (`planLedgerCommand(timeZoneId:)`).
  - An adjustment sent without a switch is rejected.
  - Schema: `aggregation_revisions.adjustment_operation_id`, a deferred foreign key to `operations`.
  - Domain rules: `domain.md` decision 20.
  - **Behaviour change:** a 110,000 total switched to 60,000 + 40,000 holdings with a +10,000 explanation now counts 110,000. Before, it counted 100,000.
- **Preview for any command (Story 3.3, T029, T031).**
  - `previewSubmission(command)` returns `CorrectionPreview`, which now also has `selectionChanges`, `aggregateBefore` and `aggregateAfter`.
  - A stale expected revision gives a `Conflict` plan, and nothing is written.
- **Account audit trail (T033, FR-017/019).** `readAccountHistory(accountId)` returns `AccountRevisionView` (name, type, currency, archived flag, reason, recorded-at), oldest first.
- **Earlier additions this round:**
  - `OperationView.remainingReversible`;
  - `writeSetting(language, 'system')`.

**Not added, by decision:**
- A separate "same-day candidates" read for observations. The `NeedsReview` subjects are exactly the movements that need an answer; movements whose order is known from instants are not listed.
- New `EntryType` or `FieldErrorCode` values. The UI switches over these enums exhaustively.

**Schema:** `command_receipts.kind` also allows `recordFxEvidence` and `adjustOwnership`. Schema v1 has not shipped, so I edited it in place and regenerated with build_runner.

**Tests:**
- `test/data/story_api_test.dart` has 12 tests:
  - FX: one date only, retry, conflict and replacement, relaunch;
  - ownership: adjustment, revise, void and validation; opening correction with new evidence;
  - switch: posting, atomicity under faults at three points, outgoing-only explanation, refusal without a switch;
  - previews: transfer selection change and aggregates, stale conflict, consistency with `previewCorrection`, coverage subjects;
  - account history.
- `migrations_test.dart` gains the new foreign-key and unique-index assertions.

**Results:** `flutter analyze` over the whole project: no issues. `flutter test`: 612 passed, 0 failed.

**Review follow-ups (decisions 19–22 approved):**
- The ownership adjustment basis is now stored on the revision and checked by replay: `ownershipBasisChanged` (domain.md decision 19).
- `ReviseRepresentationChoicePayload` repairs a switch, together with its posted adjustment (decision 20).
- `RetireFxEvidencePayload` retires a standalone FX record without replacement (decision 22).
- `previewSubmission` now looks up the receipt first, exactly like `submit`: a retry previews `AlreadyCommitted`, and a reused ID with another payload gives `Conflict(commandIdReused)`.
- Schema v1 additions:
  - `operation_revisions.basis_minor` / `basis_currency`;
  - `aggregation_revisions.supersedes_id` (unique, self foreign key);
  - the append-only table `fx_evidence_retirements`;
  - `command_receipts.kind` now also allows `reviseRepresentation` and `retireFxEvidence`.
- The snapshot's context holds only effective representation choices. `LedgerSnapshot.aggregationHistory` keeps every choice, and `GroupView.history` reads it.

**Open:** the device-only `integration_test/story_1_setup_test.dart` belongs to the UI agent. It still expects 200,000 after the explained switch and must change to 210,000. I have not run it.

## Draft date evidence (FR-016, ACC-06): draft format v2

**Recorded:** 2026-10-11. **Problem:** a resumed entry draft lost the confirmed pasted-date reading, so it posted as `userEntered`.

**Fix:**
- `EntryDraft` now holds the full `EffectiveDate` (`effectiveDate`). `date`, `timeZoneId` and `dateSource` are derived from it, and `dateInterpretation` is a new getter. `submitDraft` posts that exact evidence.
- New methods:
  - `confirmPastedDate(DateCandidate)` sets source `pasted` and keeps the original text and reading;
  - `withEffectiveDate(EffectiveDate)` sets the full evidence.
- `edit()` gained `type` and `clearCategory`, so editing those fields keeps the date evidence. Changing the date through `edit(date:)` still records `userEntered` without a reading.
- `EntryDraft.restore` gained optional `interpretation`, `localTime` and `utcOffsetMinutes` (a confirmed instant).
- `EntryDraftBody` gained `pendingCandidates` and `pendingSuggested`, so unconfirmed pasted text keeps the readings that were offered. The suggestion is a locale hint, never a confirmation.

**Format:**
- Draft format version 2 adds `effectiveDate`, `pendingCandidates` and `pendingSuggested` to entry bodies.
- Version 1 drafts still decode, without those fields.
- A version 2 body whose full date disagrees with its summary fields is unreadable, per the existing rules.
- `CommandDraftBody` payloads already stored the full `EffectiveDate`.

**Tests:** three tests in `test/data/story_api_test.dart`:
- confirm a pasted date, save, relaunch, load, then `submitDraft` posts `pasted` with its interpretation;
- the pending candidates round-trip;
- a typed date drops the reading;
- an instant round-trips;
- version 1 drafts decode, and inconsistent version 2 drafts are unreadable.

## Stories 3–4 review support (2026-10-11)

- **Fee payer.** A transfer fee payer that is not a tracked endpoint is rejected (`feeAccountId invalidEndpoint`). Before, cash→stocks with fee payer fund debited fund 50.
- **Covered balance read.** `LedgerService.readCoveredBalance({accountId, effectiveDate, coverage?, pendingCommandId?})` returns `CoveredBalance{balance, issues, errors}`. It is exported from `ledger_service.dart`. It gives the same covered balance the sale's `recordedPreSaleBalance` check uses, honouring same-day coverage. Nothing is written. Domain rules: `domain.md` decision 23.
- **Coverage links.** Observation and sale coverage IDs are validated like opening coverage.
- **Form drafts (ACC-10).** `FormDraftBody({editor, fields, version = 1})` holds a half-filled editor form.
  - `editor` is a `FormEditorKind`: `transfer`, `fxEvidence`, `untrackedLink`, `sale` or `observation`.
  - It is stored, listed, loaded and discarded like any draft (draft kind `form`; the `drafts.kind` CHECK was widened). It is encrypted and outside the ledger revision.
  - It is never submittable: `submitDraft` returns `ValidationFailed(draftId notAllowedForMode)`.
  - Limits: at most 64 fields, keys matching `[A-Za-z0-9_.-]{1,64}`, values up to 2,000 characters, 16,000 characters in total, and a version from 1 to 1000. Violations throw `ArgumentError` on construction.
  - On decode, the same limits are re-checked and an unknown editor makes the draft unreadable.
- **Tests.** `test/data/stories34_support_test.dart` has 8 tests.
- **Results.** The whole-project analyze is clean. The full suite passes: 502 non-presentation tests and 160 presentation tests. The UI agent had already added `FormDraftBody` cases to its draft switches.
