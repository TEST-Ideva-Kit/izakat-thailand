# 004 Phase 3 host validation record (T011–T013)

**Date:** 2026-10-17. **Policy:** `provisional-2026.1`, **UNAPPROVED**. Synthetic data only.

> This record shows that the planning schema, repository, service and evaluation runner work on real encrypted files on the development host. It is not religious approval, not device or emulator evidence and not a performance baseline. Every result is provisional and `isCertified` is false. ACC-15 to ACC-18 stay open.

## Toolchain and commands

Flutter 3.47.7, Dart 3.13.5, Drift 2.34.0, sqlite3 3.7.0 (SQLite3MultipleCiphers), macOS arm64 host; run from `apps/mobile/`. No dependency added: `pubspec.yaml` and `pubspec.lock` are unchanged.

| Command | Result |
|---|---|
| `flutter test` before Phase 3 (baseline) | 1154 passed |
| Each new suite before its implementation existed | failed to load (red) |
| `dart run build_runner build --delete-conflicting-outputs` | `ledger_database.g.dart` regenerated (never hand-edited) |
| `flutter test test/data/migrations_planning_test.dart` | 19 passed |
| `flutter test test/data/migrations_test.dart` (002, renumbered) | 20 passed |
| `flutter test test/data/planning_repository_test.dart` | 21 passed |
| `flutter test test/data/planning_transaction_test.dart` | 20 passed (14 in-process fault points, 6 SIGKILL runs) |
| `flutter test test/zakat/planning_service_test.dart` | 14 passed |
| `flutter test` (full host suite) | **1235 passed**, 0 failed (1154 + 81) |
| `flutter analyze` | No issues found |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | 0 changed |

## T011 — schema v2 and migration

- **Ordering.** 005 T003 has not landed, so the planning step is **schema v2** (`planningSchemaVersion = 2`, `LedgerMigrationPlan.current = v2`); 005 becomes v3 and must upgrade a real v2 fixture (data model, "Schema version ordering").
- **Real v1 fixture** (`test/fixtures/schema_v1_fixture.dart`, shared with 005 T003): the exact `sqlite_master` DDL (25 tables, 4 indexes, 46 triggers) captured from a database created by the v1 code at commit 35b9776, replayed into a new encrypted file, then seeded through the 002 code path (`LedgerService`, `LedgerRepository`, `DraftRepository`) under the v1 plan with synthetic rows in **every** v1 table (accounts and revisions, openings, ownership evidence, income, expense, correction, void, transfer with fee, valuation with coverage, selection, aggregation group and representation, FX evidence and retirement, category, template, occurrence, draft, setting, projection rows). A test proves every captured statement is byte-identical to the same object created by the current code, so the fixture cannot drift from v1.
- **Fresh creation** at v2: every planning table, CHECK and trigger, `planning_meta` at revision 0, every table STRICT, `foreign_keys` on, `integrity_check` ok. A test-only v1 plan still creates exactly the v1 schema.
- **Upgrade v1 → v2** preserves every v1 row (only `dataset_meta.schema_version` changes), every v1 trigger and constraint byte for byte, keeps the ledger revision, `foreign_key_check` clean; the upgraded schema equals a fresh v2 schema; reopening does not repeat the step; the 002 ledger reads and commits after the upgrade; a v2 file is refused by a v1 build (`schemaTooNew`).
- **Injected failure mid-step** (after the step created its tables) rolls back to an openable v1 with the v1 schema and rows; a later normal open upgrades it. No destructive fallback.
- **Triggers:** append-only pairs on all 11 planning history tables; `planning_meta` and `zakat_payments` no-delete; the payment pointer triggers; the planning-revision triggers (+1 only, with a matching receipt); sealed snapshot children; `planning_meta_identity`. Rows without their receipt cannot commit (deferred FKs). Snapshot CHECKs reject, for example, a provisional amount without `dueProvisional`.
- **`beforeOpen`** fails closed (`integrityFailure`) for each missing planning trigger (all 32 checked one by one) and for a missing `planning_meta` row.

## T012 — repository and combined transaction

- **Receipt first:** an identical retry returns the saved receipt after the planning revision moved; a changed payload is `commandIdReused`; a stale planning revision and, for `saveSnapshot`, a stale ledger revision are `staleRevision`; rejections write nothing (table dumps unchanged).
- **Every command kind** (all 14) writes its rows, one receipt and one planning revision bump in one transaction, and never changes the ledger revision (except the combined command).
- **Combined command:** only through `submitWithExpense` (the plain path refuses it). One transaction writes the 002 expense (its receipt, ledger revision +1) and the payment (`createdExpense`, its planning receipt with `ledger_command_id`, planning revision +1). A retry with both IDs returns both receipts. A ledger rejection, a planning rejection, a stale ledger revision or a ledger command ID already used alone writes neither part.
- **Fault injection in-process** at every planning point (plain command and combined) and at the 002 points inside the combined command (`beforeWrite`, `betweenLegs`, `beforeReceipt`, `afterReceiptBeforeCommit`): only the old state survives, no commit is announced on either stream, the 002 snapshot cache is not advanced, and the retry commits once. A failure after COMMIT loses only the acknowledgement; the retry returns both saved receipts.
- **Process death:** a separate process parks at `planning:beforeWrite`, `ledger:beforeReceipt`, `planning:betweenParts`, `planning:beforeReceipt`, `planning:afterReceiptBeforeCommit` and `planning:afterCommitBeforeAck` and is SIGKILLed; the reopened file (production opener, `integrity_check`, `foreign_key_check`) holds exactly the old or exactly the new state, and the retry commits once or returns both receipts. Limits as in 002 T021: host file system, SIGKILL not power loss.
- **FX-09:** a saved FX-03 estimate (base 40,000,000; 1,000,000 provisional) is byte-identical in all snapshot tables after a later 300,000.00 expense, a backdated correction, a selection change and a later price; it decodes to the same canonical fields and still reproduces from its stored inputs.
- **Concurrency:** 10 concurrent planning submits serialize into revisions 1–10; 6 identical retries commit once; planning and ledger writes interleave on the one serial queue without mixing.

## T013 — service, evaluation runner and availability guard

- Every contract returns its documented variants through `ZakatPlanningService` (committed, already committed, validation failed, both conflicts, needs review, storage unavailable, disabled; combined committed and rejected; timeline with the "anniversary reached" task that disappears once saved; review, preview, save; list with `NoRevision` and, after a backdated correction, `RevisedEstimate([ledgerCorrection])` linked to the original; prices with active, replaced and retired states; assertions with history, withdrawals and the separate inferred start; scope history; payments filtered by date and void state).
- A ledger commit during a run discards the stale result (no published view at the stale revision); a planning commit shows the previous view as `updating`, then the new one; every published view matches the revisions read in one transaction.
- Evaluations run through `Isolate.run` (a test proves the task runs in another isolate); an evaluator exception gives `unavailable(evaluationFailed)` and ledger reads and writes still succeed.
- While the dataset is locked or closed, every call returns `storageUnavailable`.
- Guard: `enabled` for `PlanningBuild.syntheticPrototype` under `provisional-2026.1`; `disabledUnapprovedPolicy` for `distributable` under an unapproved policy (every call then returns the guard code and writes nothing); `enabled` for an approved test version. Plain release-mode logic (no `assert`, no build-mode flag).
- **Host measurement only:** the 10,000-operation, 50-account 002 performance seed shows `updating` first and its first ready view in **1312 ms** (macOS host, Dart VM JIT, isolate evaluation). Not device evidence.

## Design decisions and deviations (recorded for review)

1. **Additive columns beyond the data model:** `benchmark_prices.replacement_reason` (a replacement's required reason must be stored to stay visible), `start_assertions.entered_hijri_end` (the domain keeps the Hijri text of a range end), `payment_allocations.currency` and `assessment_benchmarks_used.price_currency` (exact `Money` decoding). No 002 table is altered.
2. **`assessment_contributions.fx_evidence_id` has no foreign key:** rates implied by transfers have no `fx_evidence` row. The rate is copied into the row. The 005 port maps the policy-input rate ID (`fx:<id>`) back to the 002 evidence ID.
3. **Stored payment state** is `void` (data model) for the domain `voided`.
4. **Planning command types** live in a new pure file, `application/planning_commands.dart` (kinds, payloads, receipt, results, `PlanningState`, planner), shared by the repository, the service and the crash child.
5. **Combined transaction hook (002 change):** `LedgerRepository.transact` plus `LedgerTransaction.submit` run the existing receipt-first check, planner, writes, receipt and bump inside one transaction on the serial queue. `submit` was refactored to share the same in-transaction code; 002 behaviour and all 002 suites are unchanged. Drift 2.34.0 nested `transaction()` would use a SAVEPOINT (RELEASE is not a commit) or run inline when unsupported; the design avoids nesting entirely. In a combined transaction the caller owns the acknowledgement point; the 002 commit is announced only after COMMIT.
6. **`saveSnapshot` revalidation:** the preview must be built at the expected ledger and planning revisions, its digest must match, it must reproduce from its own stored inputs, every benchmark used must be an active record (its ID is stored), the policy must be implemented by the build, and an anniversary with an open (not withdrawn, not superseded) estimate accepts only a linked revision.
7. **Availability is not applied to the 005 ports:** saved records stay readable for reports and backup (D-09); the ports are gated only by storage state.
8. **Kill points:** the six SIGKILL boundaries are those named by the task; the other 002 boundaries inside the combined command are covered in-process. The child start timeout is 5 minutes because, under the full parallel suite, `dart run` waits for the 002 crash suite's children (one timeout at 2 minutes was seen on the first full run; it passed alone and in the next full run).

## Changes outside the 004 files

- 002: `ledger_database.dart` (planning tables, `planningTables`, `nowUtcMicros`), `migrations.dart` (v2 step, triggers, `schemaTriggersFor`, version-aware creation and `beforeOpen`), `ledger_repository.dart` (`transact`, `LedgerTransaction`, `LedgerWriteRejected`; `submit` shares the in-transaction code), regenerated `ledger_database.g.dart`.
- 002 tests: `test/data/migrations_test.dart` and `test/support/lifecycle_scenarios.dart` now use a test-only step one version above the shipped schema (previously hard-coded v2); no assertion was relaxed.
- 004 T009 file `snapshots.dart`: public `decodeEnumList` and `decodeIssueList` for stored code lists.

## Final review fixes (2026-10-18)

- **F4, report policy status.** The 005 assessment report adapter (`planning_sources.dart`) now takes the approval status from the build's policy (`policyById(id)?.status`), as the planning queries do. A stored `policy_status` that contradicts that policy is `LedgerDataCorrupt`, and the report returns `storageUnavailable`. An approved label is never shown on the strength of the stored text. Test: `zakat_report_sources_test.dart` ("a stored policy status that contradicts ..."). It crafts the row by dropping the append-only trigger, and it failed first. Full host suite: 1645/1645 passed.
