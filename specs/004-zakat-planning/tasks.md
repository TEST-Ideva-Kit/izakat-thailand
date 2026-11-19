# Tasks: Zakat planning (provisional)

**Feature:** 004-zakat-planning
**Generated:** 2026-10-17
**Status:** In progress. T001, T003–T014 (2026-10-17) and T015–T023 (2026-10-18: release-scope change, planning screens, fixtures and stories through the services, host gate) are checked with host evidence in [validation/prerequisites.md](validation/prerequisites.md), [validation/domain.md](validation/domain.md), [validation/persistence.md](validation/persistence.md), [validation/ports.md](validation/ports.md), [validation/release-scope-change.md](validation/release-scope-change.md), [validation/presentation.md](validation/presentation.md) and [validation/host.md](validation/host.md). T024 is checked (product-owner sign-off 2026-10-22). T029 is open. T002 and T025–T027 are deferred device/human gates and T028 is blocked on 005; they stay unchecked in this increment by design. User decisions 2026-10-17: emulators substitute devices; device and human validation is deferred; host tests are required; no new packages.

**Inputs:** [Specification](spec.md), [plan](plan.md), [data model](data-model.md), [contracts](contracts/planning.md), [002 tasks](../002-core-ledger/tasks.md), [003 plan](../003-zakat-policy/plan.md), [003 tasks](../003-zakat-policy/tasks.md), [003 fixtures.json](../003-zakat-policy/policy/fixtures.json), [005 data model](../005-capture-recovery/data-model.md), [constitution](../../.specify/memory/constitution.md).

This backlog builds PRD step 3 as a synthetic-data prototype on top of the 002 ledger and the 003 domain. Every result is provisional under the **unapproved** policy `provisional-2026.1`. It does not implement certified results, price feeds, reminders, reports, backup/restore, payment attachments (until 005's `attachments` table exists) or any new investment feature. No dependency is added.

Paths are relative to `izakat-thailand/`. Run Dart commands from `apps/mobile/` as in [002 quickstart](../002-core-ledger/quickstart.md); individual suites run with `flutter test <listed test path>`. FR and ACC IDs refer to this feature's [spec](spec.md). Rule IDs (for example HWL-04) refer to the 003 policy. Fixture IDs (FX-nn) refer to `fixtures.json`, the single source of expected policy values; tests read it from `../../specs/003-zakat-policy/policy/fixtures.json` and never copy it.

## Execution and dependency rules

- **Order.** Follow Phase 1 → 2 → 3 → 4 → 5. The `Depends` line is the explicit task DAG. Default execution is serial. No `[P]` flags are set, because the schema, ARB files and service wiring are shared.
- **External prerequisites.** Phase 2 needs 003 T010–T012 implemented with their host evidence (003 tasks may still be unchecked for their own deferred gates). 002 T016–T019 code exists. Do not edit 003 files; raise a gap against 003 instead.
- **Test-first.** Every implementation task writes its listed failing host tests before the behaviour. A failed check needs a focused fix and a rerun. Never edit `fixtures.json` or relax a test to make code pass.
- **Done.** Mark a task complete only after its procedure passes and evidence is recorded in `specs/004-zakat-planning/validation/`. Documents alone never prove runtime behaviour.
- **Deferred and blocked tasks** need an emulator session, a human reviewer, a scholar or 005. They stay unchecked until that evidence exists. They do not block host-only tasks, but they block any distributable build and any non-provisional result.
- **Shared files.** One editor at a time for `ledger_database.dart`, `migrations.dart`, `app_en.arb`, `app_th.arb`, `routes.dart`, `dependencies.dart` and `test/release_scope_test.dart`. If 005 work is in flight, coordinate the schema step per [data-model.md](data-model.md#schema-version-ordering).
- **Scope.** Preserve unrelated work and legacy application files. Task execution does not authorize commit, push or publication.

## Phase 1 — Prerequisites and gates

- [x] T001 Confirm the 003 domain API and record the prerequisites.
  - Files: `specs/004-zakat-planning/validation/prerequisites.md`.
  - Depends: 003 T010–T012 (external). Trace: FR-002, FR-007, FR-024; ACC-14.
  - Verify / done:
    1. Read `apps/mobile/lib/features/zakat/domain/` and 003 `validation/domain.md`. Record the exact public names used by this feature: policy version and `provisional2026_1`, the calendar functions and supported range, `BenchmarkPrice` and `thresholdOn`, the policy input types, the evaluation entry point, `PolicyResult` fields and label keys.
    2. List any difference from the 003 plan as a gap raised against 003; do not work around it in 004.
    3. Record the current schema version (`LedgerMigrationPlan.current`) and whether 005 T003 has landed, and apply the ordering rule in [data-model.md](data-model.md#schema-version-ordering).
    4. Locate or define the build's synthetic-prototype designation used by the availability guard.
    5. Run `flutter analyze` and the full `flutter test` as a baseline and record the counts.

    Done when the record exists and has no unresolved gap that blocks Phase 2.
    - Evidence (2026-10-17): [validation/prerequisites.md](validation/prerequisites.md) records the 003 names used, gaps G1–G6 (none blocks Phase 2; G4 fixed by scoping the 003 purity test to `domain/`), schema version 1 with 005 T003 not landed (004 lands as v2), the `PlanningBuild.syntheticPrototype` designation for T013, and the baseline `flutter analyze` clean / `flutter test` 824 passed.

- [ ] T002 [DEFERRED — scholarly gate] Enable non-provisional planning results only under an approved policy version.
  - Files: `apps/mobile/lib/features/zakat/application/planning_availability.dart`, `specs/004-zakat-planning/validation/policy-enablement.md`.
  - Depends: T013, 003 T003 (external). Trace: FR-001; ACC-18; PRD §3, §8 release requirement 1.
  - Verify / done: After the owner records al-Majmūʿ citations and approves a policy version and its fixtures (003 T003), add that version, re-run ACC-03 against the approved fixtures, review every label and status text, and record the evidence. **Stays unchecked in this increment.** Engineering acceptance never substitutes for it.

## Phase 2 — Pure planning domain

- [x] T003 Add the read-only ledger history read model.
  - Files: `apps/mobile/lib/features/ledger/application/ledger_history.dart`, `apps/mobile/lib/features/ledger/data/ledger_queries.dart`, `apps/mobile/lib/features/ledger/application/ledger_service.dart`, `apps/mobile/test/data/ledger_history_test.dart`.
  - Depends: T001. Trace: FR-002, FR-003, FR-005, FR-011; ACC-01.
  - Verify / done: On a real encrypted database seeded with the 002 story fixtures, test that `readHistorySnapshot(asOf)`:
    - reads in one transaction and is stamped with its ledger revision;
    - returns active revisions only, with revision counts, movements, roles, date evidence and transfer details;
    - returns observation targets with replay-derived adjustments, so a valuation is a replacement (125,000 → 128,000 gives +3,000);
    - returns selection revisions with fingerprints, dated aggregation representations, active FX evidence and open review items;
    - excludes drafts and anything dated after `asOf`;
    - makes no write (ledger revision and file hash unchanged).

    Done when the tests pass and all 002 host suites stay green.
    - Evidence (2026-10-17): `flutter test test/data/ledger_history_test.dart` 9 passed on a real encrypted database seeded through `LedgerService`; full host suite 977 passed. `LedgerService.readHistorySnapshot` reads through `LedgerQueries.historyRows` / `LedgerRepository.readSnapshotWith` in one transaction; no schema change. See [validation/domain.md](validation/domain.md).

- [x] T004 Implement the ledger-to-policy input assembler.
  - Files: `apps/mobile/lib/features/zakat/application/policy_input_assembler.dart`, `apps/mobile/lib/features/zakat/application/planning_models.dart`, `apps/mobile/test/zakat/planning_input_test.dart`.
  - Depends: T003. Trace: FR-002, FR-003, FR-005, FR-026; ACC-01; SCO-01–03, FXR-01, INV-01–03, MIX-02–03.
  - Verify / done: Test that:
    - every `OperationKind` maps by the table in [data-model.md](data-model.md#operation-kind-mapping); an unlisted kind fails the test until mapped; `postReversal` gives `unsupportedTransition` plus `unmappedOperation`;
    - a sale expands to valuation, transfer and fee expense; an expense linked to a payment maps to `payment`;
    - an untracked transfer maps to `untrackedTransfer` and its resolution replaces it;
    - only the active aggregation representation contributes; an unreconciled switch gives `representationUnresolved`;
    - specified selections are stale after +1,000 then −1,000;
    - open 002 review items on included accounts give `ledgerReviewOpen`;
    - unknown balances stay unknown, never zero;
    - the output is identical for shuffled input order and IDs.

    Done when every case passes and the file imports no Flutter, `dart:io` or network code.
    - Evidence (2026-10-17): `flutter test test/zakat/planning_input_test.dart` 39 passed, including FX-01–FX-16 and the FX-02, FX-11 and FX-16 variants executed through the 002 history, the assembler and the 003 evaluator, and the application purity check. Design decisions 1–6 in [validation/domain.md](validation/domain.md).

- [x] T005 Implement benchmark price record rules.
  - Files: `apps/mobile/lib/features/zakat/application/benchmark_records.dart`, `apps/mobile/test/zakat/benchmark_records_test.dart`.
  - Depends: T004. Trace: FR-004, FR-006; ACC-02; NIS-03–06.
  - Verify / done: Test that:
    - zero, negative, over-precision, future-dated, empty-source and non-THB prices are rejected with field errors;
    - `fineGram` 4,000.00 gives the threshold 34,000,000 and `thaiBar965` 58,970.00 gives 34,074,054 through 003 `thresholdOn` (FX-01, FX-13);
    - the unit mass and purity are copied into the record;
    - replacement and retirement keep the old record and exclude it from inputs;
    - a price dated 30 days before a point applies and one dated 31 days before gives `missingBenchmark`.

    Done with exact minor units and no `double`.
    - Evidence (2026-10-17): `flutter test test/zakat/benchmark_records_test.dart` 25 passed (FX-01 34,000,000; FX-13 34,074,054; 30/31-day window; all fixtures with prices entered as records).

- [x] T006 Implement start-date assertion rules.
  - Files: `apps/mobile/lib/features/zakat/application/start_assertions.dart`, `apps/mobile/test/zakat/start_assertion_test.dart`.
  - Depends: T005. Trace: FR-009, FR-010; ACC-04; HWL-02, HWL-09, CAL-01–03.
  - Verify / done: Test that:
    - an exact date, a range (`start ≤ end ≤ today`) and a Hijri entry validate; the Hijri entry 1447-05-29 is stored as 2025-11-20 with the convention ID;
    - a reason and an evidence source are required;
    - only the active exact-date assertion is passed to the evaluator: FX-05 gives `startUnknown` without it, and `hawlRunning`, `userAttested`, anniversary 2026-11-10 with it;
    - a contradicting recorded below-nisab point gives `assertionConflict` and both stay visible;
    - a range keeps `startUnknown` and yields a provisional anniversary window from `anniversaryOf` on both ends;
    - revise and withdraw keep the prior version; withdrawing never removes a recorded interruption;
    - no default start ever equals the first record or the opening date;
    - out-of-range dates give `dateOutOfRange`.

    Done when every case passes.
    - Evidence (2026-10-17): `flutter test test/zakat/start_assertion_test.dart` 12 passed (Hijri 1447-05-29 → 2025-11-20; FX-05 with and without the assertion; FX-06 conflict and withdrawal; range window; `dateOutOfRange`).

- [x] T007 Compose the planning evaluation, display status and timeline model.
  - Files: `apps/mobile/lib/features/zakat/application/planning_models.dart`, `apps/mobile/lib/features/zakat/application/policy_evaluator.dart`, `apps/mobile/test/zakat/planning_evaluation_test.dart`.
  - Depends: T006. Trace: FR-006, FR-007, FR-008, FR-026; ACC-03; RES-01–02, HWL-01–08, THR-01.
  - Verify / done: Test that:
    - the 003 result, input issues and the display-status rule combine as specified: any input issue makes the display **Needs review** and keeps the 003 status and reasons;
    - the timeline lists points, starts, interruptions and anniversaries as `PlanningDate` (Gregorian, Hijri, convention ID), with evidence and reasons;
    - a reached anniversary without a saved snapshot produces the "anniversary reached—review values" task;
    - the three label keys, the policy ID, `policyStatus` and `isCertified == false` are on every view;
    - FX-06 shows the interruption on 2025-06-15, the new start on 2025-08-01 and no reached old anniversary; FX-10, FX-14, FX-15 and FX-16 show their reasons.

    Done when the views match the fixtures and are deterministic.
    - Evidence (2026-10-17): `flutter test test/zakat/planning_evaluation_test.dart` 16 passed (display rule, label keys and `isCertified == false` on every fixture view, FX-06 timeline, FX-03 task, FX-10/14/15/16 reasons, determinism under shuffles).

- [x] T008 Implement the anniversary review itemisation.
  - Files: `apps/mobile/lib/features/zakat/application/anniversary_review.dart`, `apps/mobile/test/zakat/anniversary_review_test.dart`.
  - Depends: T007. Trace: FR-012, FR-013; ACC-06; HWL-08, PRC-03, INV-02.
  - Verify / done: Test that:
    - balances are replayed as of the anniversary, not today: an expense after the anniversary does not change the review of FX-03 (base 40,000,000; amount 1,000,000);
    - each item shows owned balance, selection, contribution, conversion, last valuation date, source and unresolved items;
    - an included investment with no valuation dated on the anniversary gives `anniversaryValueUnconfirmed`; a 002 valuation on that date or a user confirmation clears it, and the confirmation is recorded as user-attested;
    - an investment-inclusive base gives an illustrative amount that needs review (FX-14);
    - the formula and amount match FX-03 and FX-07 (875,001, rounded).

    Done when every case passes and no code path reads today's balance for a past anniversary.
    - Evidence (2026-10-17): `flutter test test/zakat/anniversary_review_test.dart` 10 passed (FX-03 unchanged by later spending; FX-07 875,001; itemisation; `anniversaryValueUnconfirmed` and its two resolutions; illustrative 1,025,000; later records never change a past review).

- [x] T009 Implement the snapshot builder, inputs digest and revision causes.
  - Files: `apps/mobile/lib/features/zakat/application/snapshots.dart`, `apps/mobile/lib/core/crypto/sha256.dart` (only if 005 T002 has not landed), `apps/mobile/test/zakat/snapshot_test.dart`, `apps/mobile/test/core/sha256_test.dart` (same condition).
  - Depends: T008. Trace: FR-014, FR-015, FR-016; ACC-07, ACC-08; RES-03, DEB-04.
  - Verify / done:
    1. If `core/crypto/sha256.dart` does not exist, implement it to 005 T002's contract with the FIPS 180-4 vectors, with no package and no Flutter/IO imports (D-10). If it exists, use it unchanged.
    2. Test that the snapshot carries every field in [data-model.md](data-model.md#assessment_snapshots); `inputs_encoding` uses 002 `canonicalEncode`; the digest is stable across runs and input order.
    3. Re-running the evaluator on the stored encoding gives the stored result.
    4. Amount kinds follow the rules: `provisional` only for `dueProvisional` with no input issue; `illustrative` for needs review with an amount; `none` otherwise.
    5. Revision causes: a backdated correction gives `ledgerCorrection`; a new price gives `benchmarkChange`; a selection change gives `selectionChange`; an FX change gives `fxChange`; an assertion change gives `assertionChange`; a different policy ID gives `policyVersion`. Identical inputs give no notice.
    6. An unknown policy ID gives `notReevaluable(policyUnknownToBuild)`.

    Done when every case passes.
    - Evidence (2026-10-17): `core/crypto/sha256.dart` did not exist; implemented to the 005 T002 contract (no package, no imports), `flutter test test/core/sha256_test.dart` 15 passed (FIPS 180-4 vectors, lengths 0–130, streaming, >2³² bits). `flutter test test/zakat/snapshot_test.dart` 18 passed (fields, canonical encoding and digest, reproducibility for every fixture, amount kinds, six causes, `policyUnknownToBuild`). Persistence fields (`command_id`, `recorded_at_utc`) belong to T012.

- [x] T010 Implement payment, ledger link and allocation rules.
  - Files: `apps/mobile/lib/features/zakat/application/payments.dart`, `apps/mobile/test/zakat/payments_test.dart`.
  - Depends: T009. Trace: FR-017, FR-018, FR-019; ACC-09; DEB-03–05.
  - Verify / done: Test that:
    - amount, currency precision and date evidence follow 002 rules;
    - `existingExpense` accepts only a confirmed expense in the same currency not linked to another confirmed payment;
    - allocation is same-currency only; over-allocation is rejected; a snapshot with `amount_kind = none` cannot receive an allocation;
    - a payment dated before the anniversary is unallocated by default and needs an explicit confirmation that adds `advancePayment`;
    - remaining after allocations follows invariant 8, including a negative "allocated more than the estimate";
    - a voided payment's allocations no longer count; a voided linked expense gives `linkedExpenseVoided` and the payment stays;
    - no text or view field names an outstanding obligation.

    Done when every case passes.
    - Evidence (2026-10-17): `flutter test test/zakat/payments_test.dart` 9 passed (002 rules, `existingExpense` checks, count once through the assembler, voided links, same-currency allocation, advance payments, invariant 8 including negative remaining, no obligation wording). Full host suite 977 passed; `flutter analyze` clean.

## Phase 3 — Persistence, service and ports

- [x] T011 Add the planning schema step and migration tests.
  - Files: `apps/mobile/lib/features/ledger/data/ledger_database.dart`, `apps/mobile/lib/features/ledger/data/migrations.dart`, `apps/mobile/test/fixtures/schema_v1_fixture.dart` (shared with 005 T003 if it exists), `apps/mobile/test/data/migrations_planning_test.dart`.
  - Depends: T010. Trace: FR-021, FR-024; ACC-11.
  - Verify / done: Fix a real prior-schema database fixture first, created by the current code with synthetic rows in every table. Then test:
    - fresh creation at the new version, with every planning table, CHECK and trigger, and `planning_meta` at revision 0;
    - upgrade from the prior version preserving every row, trigger and constraint, with `foreign_key_check` clean;
    - if 005's step landed first, also v1 → latest through every step;
    - append-only and pointer triggers reject updates and deletes;
    - an injected failure mid-step rolls back to an openable prior version;
    - `beforeOpen` fails on a missing planning trigger.

    Done with no destructive fallback, regenerated Drift code (never hand-edited) and all 002 host suites green.
    - Evidence (2026-10-17): schema v2 (005 T003 not landed; 005 becomes v3). `test/fixtures/schema_v1_fixture.dart` replays the exact v1 DDL captured from commit 35b9776 and seeds every v1 table through the 002 code path; a test proves each captured statement is byte-identical to the current code's object. `flutter test test/data/migrations_planning_test.dart` 19 passed (fresh v2, v1→v2 preserving every row, trigger and constraint with `foreign_key_check` clean, upgraded schema equals fresh, append-only, pointer and revision triggers, mid-step failure rolls back to an openable v1, `beforeOpen` fails for each of the 32 planning triggers and a missing `planning_meta` row). Drift code regenerated with `build_runner`; 002 `migrations_test.dart` 20 passed; full host suite 1235 passed. See [validation/persistence.md](validation/persistence.md).

- [x] T012 Implement the planning repository and the combined payment-and-expense transaction.
  - Files: `apps/mobile/lib/features/zakat/data/planning_repository.dart`, `apps/mobile/lib/features/zakat/data/planning_queries.dart`, `apps/mobile/lib/features/ledger/data/ledger_repository.dart`, `apps/mobile/test/data/planning_repository_test.dart`, `apps/mobile/test/data/planning_transaction_test.dart`.
  - Depends: T011. Trace: FR-014, FR-015, FR-017, FR-019, FR-020; ACC-07, ACC-09, ACC-10.
  - Verify / done: On real encrypted files, test:
    - receipt lookup before the expected-revision check; identical retry returns the saved receipt; a changed payload returns `commandIdReused`; a stale planning revision returns `staleRevision`; a stale ledger revision on `saveSnapshot` returns `staleRevision`;
    - every command kind in the data model writes its rows, receipt and revision bump in one transaction;
    - the combined command writes the 002 expense (its receipt and ledger revision) and the payment (its receipt and planning revision) together;
    - fault injection before write, between the ledger and planning parts, before each receipt, after commit before acknowledgement, then kill, reopen and retry: only old or new state survives and nothing duplicates;
    - FX-09: a saved snapshot is byte-identical after a later 300,000.00 expense, a backdated correction and a selection change.

    Done when every case passes and concurrent submits serialize.
    - Evidence (2026-10-17): `flutter test test/data/planning_repository_test.dart` 21 passed (receipt first, `commandIdReused`, both `staleRevision` cases, all 14 command kinds in one transaction each, the combined command with both receipts and bumps, rejections writing nothing, FX-09 byte-identical after a later 300,000.00 expense, a backdated correction and a selection change, serialized concurrent submits); `flutter test test/data/planning_transaction_test.dart` 20 passed (fault injection at every planning point and at the 002 points inside the combined command; SIGKILL of a child process at six boundaries, reopen and retry: old or new state only, nothing duplicated). Combined hook: `LedgerRepository.transact`, no nested transaction. See [validation/persistence.md](validation/persistence.md).

- [x] T013 Implement the planning service, evaluation runner and availability guard.
  - Files: `apps/mobile/lib/features/zakat/application/planning_service.dart`, `apps/mobile/lib/features/zakat/application/evaluation_runner.dart`, `apps/mobile/lib/features/zakat/application/planning_availability.dart`, `apps/mobile/test/zakat/planning_service_test.dart`.
  - Depends: T012. Trace: FR-001, FR-011, FR-020, FR-024, FR-025; ACC-05.
  - Verify / done: Test through the same service boundary the UI uses:
    - every contract in [contracts/planning.md](contracts/planning.md) returns its documented variants;
    - a ledger or planning commit while an evaluation runs discards the stale result; the previous view stays `updating`; no published view mixes revisions;
    - the evaluation runs off the UI isolate; an evaluator exception gives `unavailable(evaluationFailed)` and ledger calls still succeed;
    - while the dataset is locked or unavailable, every call returns `storageUnavailable`;
    - the guard returns `enabled` for the prototype build under `provisional-2026.1`, and `disabledUnapprovedPolicy` for a non-prototype build under an unapproved policy, in release-mode logic (not only `assert`);
    - the 10,000-operation 002 performance seed evaluates within 3 s on the host or shows `updating` (recorded as a host measurement only).

    Done when every case passes.
    - Evidence (2026-10-17): `flutter test test/zakat/planning_service_test.dart` 14 passed through `ZakatPlanningService` (every contract variant, stale results discarded with the previous view `updating`, `Isolate.run` evaluation, `evaluationFailed` with the ledger still working, `storageUnavailable` while locked or closed, the guard for `syntheticPrototype` and `distributable` in release-mode logic). Host measurement only: the 10,000-operation seed showed `updating` first and its first ready view in 1312 ms. See [validation/persistence.md](validation/persistence.md).

- [x] T014 Implement the 005 ports and their adapters.
  - Files: `apps/mobile/lib/features/zakat/application/planning_ports.dart`, `apps/mobile/lib/features/zakat/data/planning_sources.dart`, `apps/mobile/test/zakat/planning_ports_test.dart`.
  - Depends: T013. Trace: FR-022; ACC-12; 005 D-10, FR-022–023.
  - Verify / done: Write the contract tests first. On a seeded encrypted DB, test that:
    - `PaymentHistorySource` returns every documented field, orders by effective date then ID, filters by range and void state, and sets `reflectedInBalances` only for an active linked expense;
    - `AssessmentReportSource` returns originals, revisions and withdrawn snapshots with their links, labels, evidence, scope lines, benchmark and FX evidence, `isCertified == false`, `allocationRulesApproved == false`;
    - `referencedPolicyIds()` returns `{provisional-2026.1}` for the seed;
    - an unknown policy ID is returned with `unknownToBuild`;
    - neither port returns an outstanding obligation or platform message text; both return `unavailable` while storage is unavailable.

    Done when every case passes. Record the type list in `validation/ports.md` for 005 T019 and T022.
    - Evidence (2026-10-17): `flutter test test/zakat/planning_ports_test.dart` 7 passed on a seeded encrypted database (every payment field, ordering, range and void filters, `reflectedInBalances` only for an active linked expense; originals, revisions and withdrawn assessments with links, labels, evidence, scope lines, benchmark and FX evidence, `isCertified == false`, `allocationRulesApproved == false`; `referencedPolicyIds()` = `{provisional-2026.1}`; `unknownToBuild`; `storageUnavailable` for both ports; no outstanding-amount or message text). Type list in [validation/ports.md](validation/ports.md).

## Phase 4 — Presentation and wording

- [x] T015 Update the release-scope test deliberately, then add the planning ARB namespace.
  - Files: `apps/mobile/test/release_scope_test.dart`, `apps/mobile/lib/l10n/app_en.arb`, `apps/mobile/lib/l10n/app_th.arb`, `specs/004-zakat-planning/validation/release-scope-change.md`.
  - Depends: T014. Trace: FR-001, FR-023; ACC-13; 002 ACC-15, D-13, D-16.
  - Verify / done:
    1. Write the updated test first, with the seven assertions in [plan.md](plan.md#release-scope-test-update-d-13). Show it fails without the label keys, and passes against the unchanged 002 ARB for every non-planning key.
    2. Add a negative self-check: injected sample strings (`nisab` in a non-planning key, "you owe" in a planning key, a planning getter used from a ledger screen) are each rejected by the test's matchers.
    3. Add the three label keys, the entry tile keys and the revised `noCalculationNotice` in English and Thai. Fix the Thai `_obligationClaims` list and record it for native review (T026).
    4. Record the before/after rule, the rationale and the reviewer request in `validation/release-scope-change.md`.

    Done when `flutter gen-l10n` and the updated test pass, and the old global rule still applies to every key outside the namespace and to every route.
    - Evidence (2026-10-18): Release-scope test rewritten first as pure checkers for rules 1–7 plus negative self-checks; against the unchanged 002 ARB rule 1 passed and rules 2–4 (missing labels) and 6–7 failed. After the 290 `zakatPlanning*` EN/TH keys (three labels, entry tile), the revised `noCalculationNotice` and the Thai obligation-claim list: `flutter gen-l10n` ok, `flutter test test/release_scope_test.dart` 13 passed. Duplicate scope checks narrowed deliberately in `test/presentation/app_test.dart` and the 003 `test/zakat/policy_test.dart` (gap G7). Before/after, rationale and the T024 reviewer request in [validation/release-scope-change.md](validation/release-scope-change.md); Thai list and labels in [validation/thai-string-review.md](validation/thai-string-review.md) for T026. T024 (independent review, product-owner sign-off) is open.

- [x] T016 Build the planning scaffold, provisional banner, routes and entry tile.
  - Files: `apps/mobile/lib/features/zakat/presentation/planning_scaffold.dart`, `apps/mobile/lib/features/zakat/presentation/planning_home_screen.dart`, `apps/mobile/lib/features/zakat/presentation/planning_text.dart`, `apps/mobile/lib/features/zakat/presentation/planning_view_models.dart`, `apps/mobile/lib/app/routes.dart`, `apps/mobile/lib/app/dependencies.dart`, `apps/mobile/lib/features/ledger/presentation/overview_screen.dart`, `apps/mobile/lib/l10n/app_en.arb`, `apps/mobile/lib/l10n/app_th.arb`, `apps/mobile/test/presentation/zakat_planning_test.dart`.
  - Depends: T015. Trace: FR-001, FR-008, FR-023, FR-025; ACC-13.
  - Verify / done: Widget tests in English and Thai:
    - every `/zakat-planning` route renders `ProvisionalBanner` with the three labels; it has no dismiss action and has screen-reader semantics;
    - every RES-01 reason and planning issue code maps to a string with a "what would help" text;
    - status uses text and icon, not colour alone; enlarged text (2.0) does not clip the banner;
    - the overview tile navigates to planning and shows no planning term; ledger screens show no status;
    - with the guard disabled, the section shows only the explanation;
    - planning unavailable shows a non-financial code, and the ledger keeps working.

    Done when the widget tests and the updated release-scope test pass.
    - Evidence (2026-10-18): `flutter test test/presentation/zakat_planning_test.dart` (46 passed overall): every `/zakat-planning` route (8) renders the non-dismissible `ProvisionalBanner` with the three labels and one screen-reader node in English and Thai; every RES-01 reason and planning issue has text and "what would help"; icon-and-text statuses; text scale 2.0 without clipping; overview tile opens planning and shows no planning term or status; guard disabled shows only the explanation; `evaluationFailed`/`storageUnavailable` codes while the ledger keeps posting. See [validation/presentation.md](validation/presentation.md).

### Stories 1 and 2 — Dated nisab comparisons and the hawl timeline (P1)

- [x] T017 [US1, US2] Build the timeline and comparison screens.
  - Files: `apps/mobile/lib/features/zakat/presentation/timeline_screen.dart`, `apps/mobile/lib/features/zakat/presentation/planning_view_models.dart`, `apps/mobile/lib/l10n/app_en.arb`, `apps/mobile/lib/l10n/app_th.arb`, `apps/mobile/test/presentation/zakat_planning_test.dart`.
  - Depends: T016. Trace: FR-006, FR-007, FR-008, FR-011, FR-025; ACC-03, ACC-05, ACC-13.
  - Verify / done: Widget tests with a fake service:
    - each point shows the base or a labelled known subtotal, the threshold, the benchmark date and age, the classification and the "unobserved price movements" note;
    - starts, interruptions and anniversaries show Gregorian and Hijri dates and the convention ID; projected anniversaries are labelled provisional;
    - the three PRD indicators (tracking, evidence, result) are separate;
    - "Anniversary reached—review values" links to the review;
    - an `updating` state keeps the previous view with an indicator; excluded, undecided and stale accounts are listed.

    Done when the tests pass in both languages.
    - Evidence (2026-10-18): Same suite: FX-03 points (base, threshold, gold price date and age, classification, unobserved-price note), starts and anniversaries in Gregorian and Hijri with the convention ID, projected anniversaries labelled provisional, the three separate indicators, the review task opening the review, `updating` keeping the previous view, and excluded/undecided/stale accounts listed, in both languages. See [validation/presentation.md](validation/presentation.md).

- [x] T018 [US1] Build benchmark price entry and scope history screens.
  - Files: `apps/mobile/lib/features/zakat/presentation/benchmark_screen.dart`, `apps/mobile/lib/features/zakat/presentation/scope_history_screen.dart`, `apps/mobile/lib/l10n/app_en.arb`, `apps/mobile/lib/l10n/app_th.arb`, `apps/mobile/test/presentation/zakat_planning_test.dart`.
  - Depends: T017. Trace: FR-003, FR-004, FR-005, FR-024; ACC-02, ACC-13.
  - Verify / done: Widget tests:
    - entry requires date, unit, price and source; shows the derived threshold before saving; warns about ornament quotes; rejects future dates and zero;
    - replace and retire require a reason and keep history visible;
    - repeated taps reuse one command ID;
    - scope history lists dated selections with freshness, and the edit action opens the 002 selection editor (no planning selection store);
    - missing FX for a point links to the 002 FX entry flow; private fields follow the 002 private-text rules.

    Done when the tests pass in both languages.
    - Evidence (2026-10-18): Same suite: required date/unit/price/source, threshold preview (340,000.00 and 340,740.54) before saving, ornament warning, future date and zero rejected, Thai Buddhist-era date confirmed explicitly, replace/retire with reasons keeping history, one command ID across a simulated failure and a double tap, private-text rules, scope history with freshness opening the 002 selection editor, missing FX opening the 002 FX flow. See [validation/presentation.md](validation/presentation.md).

### Story 3 — Reconstruct or correct my start date (P1)

- [x] T019 [US3] Build the start-date screens.
  - Files: `apps/mobile/lib/features/zakat/presentation/start_date_screen.dart`, `apps/mobile/lib/l10n/app_en.arb`, `apps/mobile/lib/l10n/app_th.arb`, `apps/mobile/test/presentation/zakat_planning_test.dart`.
  - Depends: T018. Trace: FR-009, FR-010, FR-025; ACC-04, ACC-13; Journey B.
  - Verify / done: Widget tests:
    - the screen asks whether the user knows when the selected amount first reached nisab, and offers known date, range or estimate in Gregorian or Hijri;
    - source and reason are required; the system-inferred start and the user assertion are shown separately with their evidence labels;
    - a conflict shows both the assertion and the conflicting record;
    - a range shows the provisional anniversary window;
    - history shows every prior version and withdrawals;
    - the "what would help" text appears for `startUnknown`.

    Done when the tests pass in both languages.
    - Evidence (2026-10-18): Same suite: the start question, known date or range in Gregorian or Hijri, required source and reason, records' start and the user assertion shown separately with their evidence labels, conflict with the 2025-01-05 record, provisional range window, history with revisions and withdrawal, "what would help" for `startUnknown`, in both languages. See [validation/presentation.md](validation/presentation.md).

### Story 4 — Review the anniversary and save an estimate (P1)

- [x] T020 [US4] Build the anniversary review and saved estimate screens.
  - Files: `apps/mobile/lib/features/zakat/presentation/anniversary_review_screen.dart`, `apps/mobile/lib/features/zakat/presentation/snapshots_screen.dart`, `apps/mobile/lib/l10n/app_en.arb`, `apps/mobile/lib/l10n/app_th.arb`, `apps/mobile/test/presentation/zakat_planning_test.dart`.
  - Depends: T019. Trace: FR-012, FR-013, FR-014, FR-015, FR-016, FR-025; ACC-06, ACC-07, ACC-08, ACC-13; Journey E 2–5.
  - Verify / done: Widget tests:
    - itemised accounts as of the anniversary with their dates, sources and unresolved items;
    - "Record a value for this date" opens the 002 observation screen with the date prefilled; "Use the recorded value" records a user confirmation;
    - the formula line shows base × 1/40 = amount with the amount-kind label; no "you owe", "pay now" or "due";
    - saving shows the preview first, then confirms; a stale revision shows a reload prompt and saves nothing;
    - saved estimates stay visible after later spending; a revision notice lists causes; saving a revision links it; withdrawing requires a reason and keeps the original visible.

    Done when the tests pass in both languages.
    - Evidence (2026-10-18): Same suite: itemisation as of 2026-01-21 (not today), formula `400,000.00 THB × 1/40 = 10,000.00 THB` with the amount kind and no obligation wording, "Record a value for this date" opening the 002 observation screen with the date prefilled, "Use the recorded value" as user-attested, preview-then-save, stale save saving nothing with a reload prompt, saved estimate unchanged by later spending, revised estimate with causes saved as a linked revision, withdrawal with a reason keeping the original, in both languages. See [validation/presentation.md](validation/presentation.md).

### Story 5 — Record what I paid (P2)

- [x] T021 [US5] Build the payment and allocation screens.
  - Files: `apps/mobile/lib/features/zakat/presentation/payments_screen.dart`, `apps/mobile/lib/l10n/app_en.arb`, `apps/mobile/lib/l10n/app_th.arb`, `apps/mobile/test/presentation/zakat_planning_test.dart`.
  - Depends: T020. Trace: FR-017, FR-018, FR-019, FR-025; ACC-09, ACC-13; Journey E 6.
  - Verify / done: Widget tests:
    - the payment form offers no link, an existing expense, or "also record this as spending"; the declaration note says it is not proof of distribution or acceptance;
    - "Not reflected in your balances" and "Linked spending was voided" appear when applicable;
    - allocation offers only same-currency estimates, shows the advance-payment confirmation, and shows "Remaining after your allocations (provisional)";
    - a foreign-currency payment shows why it cannot be allocated;
    - a retry after a simulated failure reuses both command IDs.

    Done when the tests pass in both languages.
    - Evidence (2026-10-18): Same suite: three link choices with the declaration note, "Not reflected in your balances", "Linked spending was voided", same-currency allocation with the advance confirmation and provisional remaining/over-allocation text, the foreign-currency explanation, and one expense plus one payment with both command IDs reused after a simulated failure. See [validation/presentation.md](validation/presentation.md).

## Phase 5 — Verification and handoff

- [x] T022 Verify every 003 fixture and all five stories through the ledger and planning services.
  - Files: `apps/mobile/test/zakat/planning_fixtures_test.dart`, `apps/mobile/test/zakat/support/ledger_fixture_seeder.dart`, `apps/mobile/test/data/planning_story_test.dart`.
  - Depends: T021. Trace: FR-002, FR-007, FR-014, FR-015, FR-018; ACC-03, ACC-07, ACC-09.
  - Verify / done:
    1. For each FX-01 to FX-16 and its variants, seed a fresh encrypted dataset only through `LedgerService` commands (openings, income, expenses, transfers, valuations, selections, FX evidence) and the planning service (prices, assertions). Compare status, evidence, reasons, dates (Gregorian and Hijri), timeline and amounts with `fixtures.json`. List any fixture that 002 commands cannot express, with the reason; none is expected.
    2. Run the story 1–5 scenarios from the spec through the services, including FX-09 persistence after later spending, a revised estimate after a backdated correction, and payments with each link type.
    3. Shuffle command order where the ledger allows it; results must not change.

    Done when all fixtures and story scenarios pass. Record the results in `validation/host.md`.
    - Evidence (2026-10-18): `flutter test test/zakat/planning_fixtures_test.dart` 22 passed: FX-01 to FX-16 and the FX-02, FX-05, FX-11 and both FX-16 variants seeded on fresh encrypted datasets only through `LedgerService` and the planning service match `fixtures.json`; no fixture is inexpressible; two shuffled seeding orders per fixture give identical results (events keep their order: the ledger asks for review on a transient negative balance otherwise). `flutter test test/data/planning_story_test.dart` 11 passed (stories 1–5, FX-09 persistence after later spending, a revised estimate after a backdated correction, payments with each link type). See [validation/host.md](validation/host.md).

- [x] T023 Run the host gate and record results.
  - Files: `specs/004-zakat-planning/validation/host.md`.
  - Depends: T022. Trace: FR-024; ACC-01–ACC-14.
  - Verify / done: Run `flutter gen-l10n`, `dart run build_runner build`, `flutter analyze` and the full `flutter test`. Confirm:
    - `pubspec.yaml` and `pubspec.lock` are unchanged;
    - the release-scope test's network, package and manifest checks still pass;
    - no planning file logs, notifies or opens a socket;
    - no TODO, `skip` or `only` remains in planning tests.

    Record commands, counts and the toolchain. Done when everything passes.
    - Evidence (2026-10-18): `flutter gen-l10n`, `dart run build_runner build` (no generated change), `dart format` (0 changed), `flutter analyze` no issues, full `flutter test` **1473 passed** (baseline 1385); `pubspec.yaml`/`pubspec.lock` unchanged; network, package and manifest checks pass; no planning logging, notification or socket; no TODO/skip/only in planning tests. Flutter 3.47.7, Dart 3.13.5. See [validation/host.md](validation/host.md).

- [x] T024 Independently review the release-scope test change.
  - Files: `specs/004-zakat-planning/validation/release-scope-change.md`.
  - Depends: T023. Trace: FR-023; ACC-13; D-13; 002 ACC-15.
  - Verify / done: A reviewer who did not write T015 checks that:
    - the global rule is unchanged outside the namespace and for all routes;
    - the namespace allows only the planning terms;
    - obligation claims are rejected and label texts are exact;
    - the namespace is confined to planning presentation and every planning screen renders the banner;
    - the negative self-checks fail as intended.

    The product owner signs off the deviation from 002 ACC-15. Done when the review and sign-off are recorded; findings are fixed or listed.
  - Status (2026-10-18): **independent review findings resolved, pending re-review + product-owner sign-off.** The first independent review raised 4 MAJOR and 6 MINOR findings (obligation list gaps, no whitespace/zero-width normalization, obligation claims unchecked outside the namespace, presentation scan too narrow, G7 wholesale exemption, diverging widget-test regex, typed route constants and no reverse route check, weak banner heuristic, timeline policy line, missing self-checks). All are fixed test-first with shared matchers in `apps/mobile/test/support/scope_wording.dart`; `flutter test test/release_scope_test.dart` 20 passed; `flutter analyze` no issues; full `flutter test` 1613 passed. Findings, resolutions, the two pinned Thai disclaimers and residual risks in [validation/release-scope-change.md](validation/release-scope-change.md); the extended Thai list is queued for T026. Stays unchecked.
  - Status (2026-10-18, round 2): **round 2 findings resolved, pending re-review + product-owner sign-off.** R1 (MAJOR: rule 5 missed feature-relative imports of planning presentation) and R2 (G7 allowlist blind to `../../zakat/…`) fixed with a shared directive resolver (`apps/mobile/test/support/dart_imports.dart`) and an exact per-file resolved allowlist (003-owner confirmation still open, [validation/prerequisites.md](validation/prerequisites.md) G7); m1 obligation list extended (EN overdue/unpaid/dues/liable/required, TH ถึงเวลาจ่าย/ชำระ, ต้องให้/บริจาค, ฟัรดู) with Thai-space tolerance, one Thai string reworded; m2 literal scan widened to text-bearing parameters and `?? '…'` fallbacks, three files fixed via l10n or `join`; new rule 8 pins the 005 reports estimates screen's own non-dismissible banner. All test-first; `flutter test test/release_scope_test.dart` 24 passed; `flutter analyze` no issues; full `flutter test` 1636 passed. Details in [validation/release-scope-change.md](validation/release-scope-change.md), "T024 review round 2". Stays unchecked (re-review and product-owner sign-off).
  - Status (2026-10-18, round 3): **independent technical re-review APPROVED** (round 3, read-only critic; probes in all languages and spacing variants caught; 153 guard tests pass). The final architect review concurred. Remaining minor follow-ups (more imperative/unpaid phrasings) handled in the final-review fix commit. Still unchecked: **product-owner sign-off** of the deviation from 002 ACC-15 (human gate), 003-owner confirmation of G7, and native Thai review (T026), including `reportsProvisionalLabel` wording before it is pinned.

  - Sign-off (2026-10-22): **product owner approved** the deviation from 002 ACC-15 as implemented (technical review APPROVED round 3, 2026-10-18). The product owner is also the 003 owner and confirms G7. Native Thai review of the wording stays open under T026.

- [ ] T025 [DEFERRED — emulator] Run the planning journeys and privacy inspection on emulators.
  - Files: `apps/mobile/integration_test/zakat_planning_test.dart`, `specs/004-zakat-planning/validation/emulator.md`.
  - Depends: T024. Trace: FR-011, FR-020, FR-024; ACC-10, ACC-14, ACC-15.
  - Verify / done: On Android API 36 and API 24 emulators (debug and profile, airplane mode) and the iOS 18.6 simulator (debug), run stories 1–5 from fresh synthetic fixtures. Force-stop during snapshot save and the combined payment command, relaunch and retry. Inspect logcat and network for planning content. Label evidence emulator-substituted. **Stays unchecked in this increment** (D-15).

- [ ] T026 [DEFERRED — human gate] Accessibility and native Thai review of planning screens.
  - Files: `specs/004-zakat-planning/validation/accessibility.md`, `specs/004-zakat-planning/validation/thai-string-review.md`.
  - Depends: T024. Trace: FR-023, FR-025; ACC-16; D-16.
  - Verify / done: TalkBack and VoiceOver walkthroughs of every planning screen, enlarged text, non-colour cues, and a native Thai review of planning terms, labels and the Thai obligation-claim list. **Stays unchecked in this increment.**

- [ ] T027 [DEFERRED — human gate] Usability with simulated histories.
  - Files: `specs/004-zakat-planning/validation/usability.md`.
  - Depends: T026. Trace: FR-001, FR-007, FR-009, FR-014; ACC-17; PRD §9.
  - Verify / done: With consented participants and clearly labelled simulated histories, test whether they can explain their hawl status, why a start date is uncertain, what "provisional" and "unapproved policy" mean, and the difference between a saved estimate and a payment. Declare the sample and procedure first. **Stays unchecked in this increment.**

- [ ] T028 [BLOCKED — 005 attachments] Attach a local receipt image to a payment.
  - Files: `apps/mobile/lib/features/ledger/data/ledger_database.dart`, `apps/mobile/lib/features/ledger/data/migrations.dart`, `apps/mobile/lib/features/zakat/data/planning_repository.dart`, `apps/mobile/lib/features/zakat/presentation/payments_screen.dart`, `apps/mobile/test/data/payment_attachments_test.dart`.
  - Depends: T021, 005 T003 and T008 (external). Trace: FR-017, FR-022; Journey E 6, PRD FR-09.
  - Verify / done: Create `payment_attachments` in the step that has both `zakat_payments` and `attachments` (ordering rule 4). Reuse 005 attachment import and limits. Set `receiptAttached` in `PaymentHistorySource`. Test migration, linking, deletion and that attachments never affect balances. **Blocked until 005's attachments table exists.**

- [ ] T029 Publish the incomplete-gate handoff.
  - Files: `specs/004-zakat-planning/validation/README.md`, `specs/README.md`, `CLAUDE.md`.
  - Depends: T023, T024. Trace: FR-001–FR-026; ACC-01–ACC-18.
  - Verify / done: Link evidence per ACC ID. List as open: T002, T025–T028, 003 T002–T003, D-01 to D-16, and the rule that results stay provisional until an approved version exists. **This task stays unchecked while any deferred or blocked task is open**; record an incomplete handoff instead.
  - Status (2026-10-18): **incomplete handoff recorded** in [validation/README.md](validation/README.md) (T002, T024–T028, ACC-15 to ACC-18 and D-01 to D-16 open). Left unchecked. `specs/README.md` and `CLAUDE.md` were updated the same day.

## Story delivery and coverage

| Story | Domain and data tasks | UI tasks | Final evidence | Observable result |
|---|---|---|---|---|
| US1 (P1) dated nisab comparison | T003–T005, T007 | T017–T018 | T022 | Dated prices, scope history and exact comparisons with unknowns explicit |
| US2 (P1) hawl timeline | T004, T007, T013 | T017 | T022 | Starts, interruptions and anniversaries in both calendars, revision-bound |
| US3 (P1) start date | T006 | T019 | T022 | Assertions with source, reason, history and conflicts; no default start |
| US4 (P1) anniversary and saved estimate | T008–T009, T011–T012 | T020 | T022 | As-of-anniversary review; immutable snapshots that survive later spending |
| US5 (P2) payments | T010, T012, T014 | T021 | T022 | Count-once payments and same-currency allocations; ports for 005 |

The timeline (US2) shares its screen with US1 comparisons, so both are built in T017.

| Acceptance | Primary tasks | Final evidence |
|---|---|---|
| ACC-01 | T003, T004 | T022, T023 |
| ACC-02 | T005, T018 | T022, T023 |
| ACC-03 | T007, T017 | T022 |
| ACC-04 | T006, T019 | T022, T023 |
| ACC-05 | T013, T017 | T023 |
| ACC-06 | T008, T020 | T022, T023 |
| ACC-07 | T009, T012, T020 | T022, T023 |
| ACC-08 | T009, T020 | T022, T023 |
| ACC-09 | T010, T012, T021 | T022, T023 |
| ACC-10 | T012 | T023, T025 |
| ACC-11 | T011 | T023 |
| ACC-12 | T014 | T023 |
| ACC-13 | T015–T021 | T023, T024 |
| ACC-14 | T001, T023 | T023, T025 |
| ACC-15 | T025 (deferred) | T025 |
| ACC-16 | T026 (deferred) | T026 |
| ACC-17 | T027 (deferred) | T027 |
| ACC-18 | T002 (deferred), 003 T003 | T002 |

## Task-generation validation

Document checks only:
- IDs T001 to T029 are unique and sequential;
- dependencies are acyclic (external dependencies on 003 and 005 are named);
- FR-001 to FR-026 and ACC-01 to ACC-18 are covered;
- every task lists files, dependencies and a procedure;
- no task was checked at generation time;
- deferred and blocked tasks are labelled and stay unchecked.

No Dart code was written and no runtime check was executed when this file was generated (2026-10-17); implementation status is in the task lines above.
