# Tasks: Personal money ledger

**Feature:** 002-core-ledger  
**Generated:** 2026-10-07  
**Status:** Implementation started. T001 and T002 are complete. T003--T040 are implemented or prepared with host/emulator/simulator evidence (2026-10-11; see `validation/README.md`), but remain unchecked: the Phase 1 physical-device gate, iOS 15, accessibility testers, baseline performance devices and the usability study are outstanding. 2026-10-17: user approved emulator/simulator substitution for physical devices in this prototype (see Execution rules); each task must be re-assessed against that policy before it is checked. Originally: T003--T005 and all downstream tasks remain unchecked pending the hard device/security gate.

**Inputs:** [Specification](spec.md), [plan](plan.md), [research](research.md), [data model](data-model.md), [contracts](contracts/ledger.md), [acceptance matrix](checklists/acceptance.md), [quickstart](quickstart.md), [constitution](../../.specify/memory/constitution.md).

This backlog implements the synthetic-data Flutter ledger prototype, including manually managed investments. It does not implement the remaining Nisab/Hawl, Hijri, calculation, capture, backup/restore, export or reminder requirements. Supabase financial storage, account login, business accounts, price feeds and asset verification are outside this increment. No dependencies are installed or approved merely by this document.

Paths below are relative to `izakat-thailand/`. Named mobile and validation files are intended targets, not existing artifacts. Each task owns its listed files and may update the shared Thai/English ARB files when its UI adds text. Generated Drift/localization files follow their generators; never hand-edit them. Test paths in each task are its acceptance harness, with required fixtures written before behavior implementation. Use the commands in quickstart; individual Dart suites run with `flutter test <listed test path>`, and device tests with `flutter test <listed integration_test path> -d <recorded device ID>` unless a native/manual release procedure is specified.

FR IDs below refer to this feature specification, not the shorter PRD numbering. ACC IDs retain the full matrix protocols; abbreviated task examples do not replace them. All money examples are THB unless another currency is stated.

## Execution and dependency rules

Follow Phase 1 → 2 → 3 → 4 → 5. Phase 1 is a hard device/security gate; unavailable hardware or unmet safety evidence blocks downstream integration and must be reported. **Prototype device policy (2026-10-17):** wherever a task below says "physical", emulator/simulator evidence labelled emulator-substituted satisfies it for this prototype, per the policy and residual-risk list in [plan.md](plan.md) Phase 1. Human gates are unchanged. The foundation spans domain and repository work before user-facing delivery. Within Phases 2 and 4, tasks are grouped by the five P1 stories; domain dependencies intentionally prevent unsafe parallel implementation of shared invariants.

The `Depends` line is the explicit task DAG. Default execution is serial; no `[P]` flags are assigned because shared contracts, storage and localization must stay consistent. Independent read-only reviews can run alongside work. This avoids implying that two tasks editing shared schema/strings are safe to run concurrently. Splitting future parallel work requires explicit file ownership and satisfied prerequisites.

Mark a task complete only after its stated procedure passes and its evidence is recorded. Domain/test-only success cannot close device/manual acceptance. Missing evidence leaves tasks unchecked. A failed check requires a focused fix and rerun of affected checks; never relabel the test to pass. Keep production data out of prototype fixtures and reports. Preserve unrelated work and legacy application files. Task execution does not authorize commit, push or publication.


## Phase 1 — Toolchain and encrypted storage feasibility (hard gate)

- [x] T001 Record the toolchain and dependency decision before installation.
  - Files: `specs/002-core-ledger/validation/toolchain.md`.
  - Depends: none. Trace: FR-018, FR-020; ACC-09, ACC-10.
  - Verify / done: Inspect available Flutter/Dart, upstream pinned-package compatibility/licenses and native backup APIs; record exact SDK/package pins, OS minimums, physical/minimum/current OS test matrix and authorization for dependency changes. Done only when the proposed pins and allowed installation scope are recorded; unresolved authority or device access remains a blocker.

- [x] T002 Create the isolated mobile shell and reproducible build.
  - Files: `apps/mobile/pubspec.yaml`, `apps/mobile/pubspec.lock`, `apps/mobile/analysis_options.yaml`, `apps/mobile/lib/main.dart`, `apps/mobile/android/`, `apps/mobile/ios/`, `apps/mobile/README.md`.
  - Depends: T001. Trace: FR-001, FR-018, FR-020; ACC-01, ACC-09.
  - Verify / done: Use only the authorized plan dependencies; pin SDK in README and lock resolved packages. Run flutter analyze and build Android/iOS release artifacts. Done when the shell builds for the recorded matrix without changing legacy apps or adding auth/network packages.

- [ ] T003 Prove encrypted open, key lifecycle and unavailable-state behavior.
  - Files: `apps/mobile/lib/platform/key_store.dart`, `apps/mobile/lib/platform/dataset_bootstrap.dart`, `apps/mobile/lib/features/ledger/data/encrypted_connection.dart`, `apps/mobile/integration_test/encrypted_storage_test.dart`.
  - Depends: T002. Trace: FR-018, FR-020; ACC-09, ACC-10.
  - Verify / done: Implement the synthetic storage spike: random 32-byte key, marker before key/DB creation, single background DB owner and release-active cipher guard before schema access. Exercise right/wrong/absent/locked keys, orphan states, interrupted initialization, valid-key corruption and I/O failure. Done when failures preserve the dataset and never show an empty replacement, zero balance or leaked key.
  - Evidence (2026-10-11): host 53/53 and Android emulator API 36 debug+profile 10/10 (`validation/storage-spike.md`). Open: physical devices, iOS runtime, real locked-key state, release-mode run, min OS.

- [ ] T004 Prove native privacy and backup exclusion.
  - Files: `apps/mobile/lib/platform/privacy_cover.dart`, `apps/mobile/android/app/src/main/AndroidManifest.xml`, `apps/mobile/android/app/src/main/res/xml/backup_rules.xml`, `apps/mobile/android/app/src/main/res/xml/data_extraction_rules.xml`, `apps/mobile/ios/Runner/AppDelegate.swift`, `specs/002-core-ledger/validation/storage-spike.md`.
  - Depends: T003. Trace: FR-018, FR-020; ACC-09, ACC-10.
  - Verify / done: On physical Android/iOS release builds inspect DB/WAL/temp/logs with synthetic markers, plaintext-client schema access, network traffic, cloud/device-transfer backup and restore. Verify iOS backup exclusion using recorded official API evidence, immediate background cover and reopen behavior. Record minimum/current OS checks too. Done only with reproducible evidence and no readable financial material or unwanted financial network payload.
  - Evidence (2026-10-11): emulator API 36 only: backup disallowed, device-transfer excludes dataset and key prefs, FLAG_SECURE, no INTERNET permission, 0 sockets, logcat clean (`validation/storage-spike.md`). Open: physical release builds, iOS backup exclusion/cover, min/current OS, real cloud/transfer restore. PrivacyCover wiring lands in T022.

- [ ] T005 Prove scoped deletion and close the blocking feasibility gate.
  - Files: `apps/mobile/lib/platform/dataset_deletion.dart`, `apps/mobile/integration_test/dataset_deletion_test.dart`, `specs/002-core-ledger/validation/storage-spike.md`.
  - Depends: T004. Trace: FR-018, FR-019, FR-020; ACC-09, ACC-10, ACC-11.
  - Verify / done: Exercise normal deletion and unavailable-dataset reset without opening DB. Validate confirmation/token against marker generation, private path and key alias before each destructive step; reject traversal, foreign aliases and missing/inconsistent/stale identities. Interrupt every file/key/marker deletion boundary and resume deletionPending. Done when removal is verified, replacement is a separate explicit action, and every Phase 1 exit criterion passes. If safety cannot be demonstrated, stop downstream work and revise the design; no silent engine substitution.
  - Evidence (2026-10-11): host deletion suites + emulator debug/profile pass; token binding, traversal/foreign-alias rejection, resume at every boundary (`validation/storage-spike.md`). Open: Phase 1 exit criteria not met (no physical device, no iOS run); gate remains closed.


## Phase 2 — Deterministic ledger domain

- [ ] T006 Implement exact money and manual FX primitives.
  - Files: `apps/mobile/lib/core/money/money.dart`, `apps/mobile/lib/core/money/currency_registry.dart`, `apps/mobile/lib/core/money/rate_evidence.dart`, `apps/mobile/test/domain/money_test.dart`.
  - Depends: T005. Trace: FR-003, FR-004, FR-011, FR-012; ACC-02, ACC-05.
  - Verify / done: Write failing boundary fixtures then implement string parsing, signed minor units, versioned precision and BigInt intermediates with int64 and aggregate overflow checks. Test positive rational FX, 3500 THB/100 USD implied rate, half-up THB rounding per contribution and missing historical rates. Done with exact expected results; no double, silent rounding or rate carry-forward.
  - Evidence (2026-10-11): domain Verify/done passed on host (`flutter test test/domain` 214/214; independent review approved after 3 rounds; see `validation/domain.md`). Left unchecked: implemented ahead of the open T005 device gate per user instruction.

- [ ] T007 Implement date evidence and shared command/result models.
  - Files: `apps/mobile/lib/core/time/effective_date.dart`, `apps/mobile/lib/features/ledger/domain/ledger_models.dart`, `apps/mobile/lib/features/ledger/domain/ledger_command.dart`, `apps/mobile/test/domain/effective_date_test.dart`.
  - Depends: T006. Trace: FR-007, FR-016, FR-017, FR-018, FR-020; ACC-04, ACC-06, ACC-08.
  - Verify / done: Test before implementing explicit operation kinds, stable IDs, expected revisions and typed results. Date-only has no invented instant; audit time never orders transactions. Ambiguous 03/04/2026 stays draft until choice, invalid dates reject, Buddhist Era conversion retains confirmed convention, timezone/locale changes preserve dates and future entries stay drafts. Done when fixture outcomes match the contracts.
  - Evidence (2026-10-11): domain Verify/done passed on host (`flutter test test/domain` 214/214; independent review approved after 3 rounds; see `validation/domain.md`). Left unchecked: implemented ahead of the open T005 device gate per user instruction.

### Story 1 — Set up my accounts and see what I selected (P1)

- [ ] T008 [US1] Implement owned accounts and dated selections.
  - Files: `apps/mobile/lib/features/ledger/domain/accounts.dart`, `apps/mobile/lib/features/ledger/domain/selections.dart`, `apps/mobile/test/domain/accounts_selection_test.dart`.
  - Depends: T007. Trace: FR-002, FR-003, FR-004, FR-005, FR-015; ACC-01, ACC-02, ACC-07.
  - Verify / done: Test supported types, immutable posted currency, explicit ownership adjustment and full/specified/excluded/undecided modes. Prove 100000 at 50% then owned withdrawal 5000 equals 45000, not 22500. Reject specified above owned or below zero. Done when missing values remain unknown and changed revision fingerprints stale specified amounts even after +1000 then -1000.
  - Evidence (2026-10-11): domain Verify/done passed on host (`flutter test test/domain` 214/214; independent review approved after 3 rounds; see `validation/domain.md`). Left unchecked: implemented ahead of the open T005 device gate per user instruction.

- [ ] T009 [US1] Implement dated portfolio counting representations.
  - Files: `apps/mobile/lib/features/ledger/domain/aggregation.dart`, `apps/mobile/test/domain/aggregation_test.dart`.
  - Depends: T008. Trace: FR-005, FR-006, FR-017; ACC-02, ACC-03.
  - Verify / done: Test 100000 total versus 60000+40000 holdings in both modes, conflicting membership and mismatched 110000 switch. Done when both selected and wealth totals count once, switches require reconciliation, new posts use active representation, historical corrections remain possible and historical cash-flow queries honor the dated representation without copied entries.
  - Evidence (2026-10-11): domain Verify/done passed on host (`flutter test test/domain` 214/214; independent review approved after 3 rounds; see `validation/domain.md`). Left unchecked: implemented ahead of the open T005 device gate per user instruction.

### Story 2 — Record income and expenses quickly (P1)

- [ ] T010 [US2] Implement routine entries, refunds and draft templates.
  - Files: `apps/mobile/lib/features/ledger/domain/entries.dart`, `apps/mobile/lib/features/ledger/domain/templates.dart`, `apps/mobile/test/domain/entries_test.dart`.
  - Depends: T009. Trace: FR-007, FR-008, FR-009, FR-016; ACC-02, ACC-04.
  - Verify / done: Write fixtures for 169000+300000=469000, then 200 expense=468800; template occurrences stay drafts. Linked 200 refund on 1000 expense nets 800 once; unlinked refund needs classification; reversal is dated and cannot exceed unreversed principal. Done when two intentional identical purchases are valid, draft/opening/valuation/transfer principal never enters cash income/expense.
  - Evidence (2026-10-11): domain Verify/done passed on host (`flutter test test/domain` 214/214; independent review approved after 3 rounds; see `validation/domain.md`). Left unchecked: implemented ahead of the open T005 device gate per user instruction.

### Story 3 — Move money into investments without duplicate spending (P1)

- [ ] T011 [US3] Implement linked transfers, fees and untracked resolution.
  - Files: `apps/mobile/lib/features/ledger/domain/transfers.dart`, `apps/mobile/test/domain/transfers_test.dart`.
  - Depends: T010. Trace: FR-010, FR-011, FR-012, FR-013; ACC-05, ACC-08.
  - Verify / done: Test same-account rejection, principal conservation, 10000 transfer+25 fee, 3500 THB/100 USD+10 THB fee and missing FX. Resolve untracked endpoint on the same logical operation; opening must predate transfer or confirmed observation covers it, with confirmed rebase if already included. Done with paired reversals and no second principal or false whole-wealth completeness.
  - Evidence (2026-10-11): domain Verify/done passed on host (`flutter test test/domain` 214/214; independent review approved after 3 rounds; see `validation/domain.md`). Left unchecked: implemented ahead of the open T005 device gate per user instruction.

### Story 4 — Update values and reconcile discrepancies (P1)

- [ ] T012 [US4] Implement observation coverage and deterministic replay.
  - Files: `apps/mobile/lib/features/ledger/domain/observations.dart`, `apps/mobile/lib/features/ledger/domain/replay.dart`, `apps/mobile/test/domain/replay_test.dart`.
  - Depends: T011. Trace: FR-014, FR-016, FR-017; ACC-06.
  - Verify / done: Test 100000+10000 with target 115,000 gives delta 5,000; correct transfer to 8,000 yields delta 7,000 with target unchanged. Test cycles/time contradictions, indivisible transfers, multiple same-day observations, backdated coverage invalidation and known negative balances. Done when uncertain chronology remains reviewable, ID order cannot manufacture overdrafts, invalid posts leave confirmed state intact and later observations do not cure earlier gaps.
  - Evidence (2026-10-11): domain Verify/done passed on host (`flutter test test/domain` 214/214; independent review approved after 3 rounds; see `validation/domain.md`). Left unchecked: implemented ahead of the open T005 device gate per user instruction.

- [ ] T013 [US4] Implement atomic full and partial sale command expansion.
  - Files: `apps/mobile/lib/features/ledger/domain/sales.dart`, `apps/mobile/test/domain/sales_test.dart`.
  - Depends: T012. Trace: FR-007, FR-010, FR-011, FR-013, FR-014; ACC-04, ACC-05.
  - Verify / done: Test full sale 128,000 to gross 130,000 fee 100 leaves investment 0 cash +129,900. Partial 100,000 removed 20,000 gross 22,000 fee 100 leaves 80,000 cash +21,900. Done when valuation/transfer/fee is one bundle, gain is not income, net-only needs fee confirmation and missing removed value/FX remains draft or review.
  - Evidence (2026-10-11): domain Verify/done passed on host (`flutter test test/domain` 214/214; independent review approved after 3 rounds; see `validation/domain.md`). Left unchecked: implemented ahead of the open T005 device gate per user instruction.

### Story 5 — Correct mistakes without losing history (P1)

- [ ] T014 [US5] Implement revisions, correction preview and dependent invalidation.
  - Files: `apps/mobile/lib/features/ledger/domain/revisions.dart`, `apps/mobile/test/domain/revisions_test.dart`.
  - Depends: T013. Trace: FR-015, FR-016, FR-017, FR-019; ACC-06, ACC-07, ACC-11.
  - Verify / done: Test correction versus void versus actual reversal, immutable originals/reasons/effective dates, observation dependency replay and targeted selection invalidation. Done when preview shows affected accounts/periods, archive preserves remaining wealth/history and unrelated accounts stay unchanged.
  - Evidence (2026-10-11): domain Verify/done passed on host (`flutter test test/domain` 214/214; independent review approved after 3 rounds; see `validation/domain.md`). Left unchecked: implemented ahead of the open T005 device gate per user instruction.

### Shared domain gate

- [ ] T015 Close the pure-domain gate with deterministic invariant suites.
  - Files: `apps/mobile/test/domain/ledger_invariants_test.dart`, `apps/mobile/test/fixtures/ledger_cases.dart`, `specs/002-core-ledger/validation/domain.md`.
  - Depends: T014. Trace: FR-003, FR-004, FR-005, FR-006, FR-007, FR-009, FR-010, FR-011, FR-012, FR-013, FR-014, FR-015, FR-016, FR-017; ACC-02, ACC-03, ACC-04, ACC-05, ACC-06, ACC-07.
  - Verify / done: Run flutter test test/domain. Add deterministic seeded permutations/conservation cases using existing test tools; persist failing seeds. Done with reproducible replay, all domain edge cases passing and no Flutter/DB/network import in domain primitives. This is domain evidence, not persistence or device acceptance.
  - Evidence (2026-10-11): domain Verify/done passed on host (`flutter test test/domain` 214/214; independent review approved after 3 rounds; see `validation/domain.md`). Left unchecked: implemented ahead of the open T005 device gate per user instruction.


## Phase 3 — Encrypted persistence and service contracts

- [ ] T016 Implement encrypted schema and non-destructive migrations.
  - Files: `apps/mobile/lib/features/ledger/data/ledger_database.dart`, `apps/mobile/lib/features/ledger/data/migrations.dart`, `apps/mobile/test/data/migrations_test.dart`.
  - Depends: T015. Trace: FR-017, FR-018, FR-019, FR-020; ACC-08, ACC-09, ACC-10.
  - Verify / done: Implement every proposed data-model table and integrity constraint, including encrypted settings/drafts and unique receipt/revision keys. Test fresh creation and an explicit test-only prior-schema upgrade fixture with failure/rollback/reopen; record first-schema limitations. Done with no destructive fallback, orphan rows or duplicate opening balance column; future shipped upgrades require real prior-version fixtures.
  - Evidence (2026-10-11): host suites + Android emulator API 36 debug/profile pass; independent review approved after 3 rounds (`validation/repository.md`). Left unchecked: open T005 device gate; no physical-device or iOS runtime evidence.

- [ ] T017 Implement serialized atomic submissions and durable receipts.
  - Files: `apps/mobile/lib/features/ledger/data/ledger_repository.dart`, `apps/mobile/test/data/transaction_test.dart`.
  - Depends: T016. Trace: FR-010, FR-013, FR-017, FR-018; ACC-05, ACC-08.
  - Verify / done: On real encrypted files, test receipt lookup before expected revision check, identical retry returning saved receipt, changed payload conflict and stale new-command rejection. Done when insert/edit/void/sale bundles, ledger revision, invalidations and receipt commit together; concurrent submits serialize and no success publishes before commit.
  - Evidence (2026-10-11): host suites + Android emulator API 36 debug/profile pass; independent review approved after 3 rounds (`validation/repository.md`). Left unchecked: open T005 device gate; no physical-device or iOS runtime evidence.

- [ ] T018 Implement revision-bound queries and projection publication.
  - Files: `apps/mobile/lib/features/ledger/data/ledger_queries.dart`, `apps/mobile/lib/features/ledger/data/projection_runner.dart`, `apps/mobile/test/data/queries_test.dart`.
  - Depends: T017. Trace: FR-005, FR-006, FR-009, FR-014, FR-015, FR-017; ACC-02, ACC-03, ACC-04, ACC-06, ACC-07, ACC-14.
  - Verify / done: Test filtered history, revision-bound pagination refresh and as-of queries; race replay against a newer commit. Done when stale output is discarded, last-known totals carry pending status, current views never mix revisions, missing FX/coverage stays incomplete and navigation cannot cancel committed replay.
  - Evidence (2026-10-11): host suites + Android emulator API 36 debug/profile pass; independent review approved after 3 rounds (`validation/repository.md`). Left unchecked: open T005 device gate; no physical-device or iOS runtime evidence.

- [ ] T019 Wire service contracts and encrypted draft persistence.
  - Files: `apps/mobile/lib/features/ledger/application/ledger_service.dart`, `apps/mobile/lib/features/ledger/application/ports.dart`, `apps/mobile/lib/features/ledger/data/draft_repository.dart`, `apps/mobile/test/data/service_contract_test.dart`.
  - Depends: T018. Trace: FR-008, FR-016, FR-017, FR-018, FR-020; ACC-04, ACC-06, ACC-08, ACC-10.
  - Verify / done: Implement submit/saveDraft/loadEntry/watchOverview/queryHistory/previewCorrection and injected Clock/IdGenerator/KeyStore/CurrencyRegistry. Done when preview revalidates on submit, denied permissions/failures preserve drafts, stable retry IDs survive reopen and service tests exercise the same boundary the UI uses.
  - Evidence (2026-10-11): host suites + Android emulator API 36 debug/profile pass; independent review approved after 3 rounds (`validation/repository.md`). Left unchecked: open T005 device gate; no physical-device or iOS runtime evidence.

- [ ] T020 Integrate lifecycle, unavailable recovery and confirmed dataset deletion.
  - Files: `apps/mobile/lib/app/storage_lifecycle.dart`, `apps/mobile/lib/platform/dataset_deletion.dart`, `apps/mobile/test/data/recovery_test.dart`, `apps/mobile/integration_test/dataset_deletion_test.dart`.
  - Depends: T019. Trace: FR-018, FR-019, FR-020; ACC-09, ACC-10, ACC-11.
  - Verify / done: Extend the spike state machine to real tables/drafts. Background cover precedes capture; quiesce transactions safely, close DB and clear financial UI caches without claiming heap zeroization. Done when key/corruption/I/O failure remains unavailable, reset works without decrypting, stale tokens fail closed, interrupted deletion resumes and verified removal includes app-managed sidecars/temp/key. No flash-erasure claim.
  - Evidence (2026-10-11): host suites + Android emulator API 36 debug/profile pass; independent review approved after 3 rounds (`validation/repository.md`). Left unchecked: open T005 device gate; no physical-device or iOS runtime evidence.

- [ ] T021 Close repository gate with crash and concurrency evidence.
  - Files: `apps/mobile/integration_test/ledger_fault_injection_test.dart`, `specs/002-core-ledger/validation/repository.md`.
  - Depends: T020. Trace: FR-010, FR-017, FR-018, FR-019; ACC-08, ACC-10, ACC-11.
  - Verify / done: Inject before write, between legs, before receipt, after receipt before commit and after commit before ACK for insert/edit/void; kill/reopen encrypted DB and retry. Done when old-or-new state only survives, same-ID old-revision retry returns receipt, changed payload conflicts, intentional identical new IDs remain distinct and migration/recovery suites pass.
  - Evidence (2026-10-11): host suites + Android emulator API 36 debug/profile pass; independent review approved after 3 rounds (`validation/repository.md`). Left unchecked: open T005 device gate; no physical-device or iOS runtime evidence.


## Phase 4 — User workflows and independent story checks

- [ ] T022 Build localized accessible app shell and presentation wiring.
  - Files: `apps/mobile/lib/app/app.dart`, `apps/mobile/lib/app/routes.dart`, `apps/mobile/lib/app/dependencies.dart`, `apps/mobile/l10n.yaml`, `apps/mobile/lib/l10n/app_en.arb`, `apps/mobile/lib/l10n/app_th.arb`, `apps/mobile/test/presentation/app_test.dart`.
  - Depends: T021. Trace: FR-001, FR-018, FR-020, FR-021; ACC-01, ACC-10, ACC-12, ACC-15.
  - Verify / done: Use Material, Navigator, ChangeNotifier/ListenableBuilder and explicit DI. Run gen-l10n and widget tests for offline bootstrap/unavailable screens, issue-code translations and privacy cover. Done with no login, hardcoded financial strings, analytics or calculation-policy prerequisite. Shared localization files have one editor at a time.
  - Evidence (2026-10-11): host widget/service tests pass (704 total); independent UI review approved after 4 rounds. Left unchecked: open T005 device gate; no iOS runtime, physical device, or TalkBack/VoiceOver evidence.

### Story 1 — Set up my accounts and see what I selected (P1)

- [ ] T023 [US1] Build personal setup, account and selection editing.
  - Files: `apps/mobile/lib/features/ledger/presentation/setup_screen.dart`, `apps/mobile/lib/features/ledger/presentation/account_screen.dart`, `apps/mobile/lib/features/ledger/presentation/selection_editor.dart`, `apps/mobile/test/presentation/setup_test.dart`.
  - Depends: T022. Trace: FR-001, FR-002, FR-003, FR-004, FR-020; ACC-01, ACC-02, ACC-12.
  - Verify / done: Widget-test supported accounts, owned-share confirmation, explicit selection and bounds; include retirement subtype/ticker as descriptive metadata only. Done with Thai/English synthetic-prototype/local-storage explanation, no verification path and persisted choices after offline relaunch.
  - Evidence (2026-10-11): host widget/service tests pass (704 total); independent UI review approved after 4 rounds. Left unchecked: open T005 device gate; no iOS runtime, physical device, or TalkBack/VoiceOver evidence.

- [ ] T024 [US1] Build overview and portfolio representation review.
  - Files: `apps/mobile/lib/features/ledger/presentation/overview_screen.dart`, `apps/mobile/lib/features/ledger/presentation/aggregation_editor.dart`, `apps/mobile/test/presentation/overview_test.dart`.
  - Depends: T023. Trace: FR-005, FR-006, FR-012, FR-015, FR-021; ACC-02, ACC-03, ACC-07, ACC-15.
  - Verify / done: Test separate wealth/known-selected totals, per-currency/as-of evidence, incomplete/stale/conflicting reasons and representation-switch reconciliation. Done with exact English label “Based on the assets and amounts you selected.” and reviewed Thai equivalent; excluded is user choice, unavailable is never zero and no Nisab/Hawl/due status appears.
  - Evidence (2026-10-11): host widget/service tests pass (704 total); independent UI review approved after 4 rounds. Left unchecked: open T005 device gate; no iOS runtime, physical device, or TalkBack/VoiceOver evidence.

- [ ] T025 [US1] Verify Story 1 independently through service and UI.
  - Files: `apps/mobile/integration_test/story_1_setup_test.dart`.
  - Depends: T024. Trace: FR-001, FR-002, FR-003, FR-004, FR-005, FR-006; ACC-01, ACC-02, ACC-03.
  - Verify / done: Start a fresh synthetic dataset; create 40,000 cash + 120,000 fund + 9,000 stocks, switch investments to undecided and verify 40,000 incomplete; check ownership and portfolio fixtures. Done on both platforms offline including cold relaunch without invoking other story screens.
  - Evidence (2026-10-11): story integration test passes on Android emulators API 36 and API 24 (debug + profile, airplane mode) and iOS 18.6 simulator (debug) (`validation/automated.md`). Left unchecked: no physical-device or iOS 15 run; T005 gate open.

### Story 2 — Record income and expenses quickly (P1)

- [ ] T026 [US2] Build quick entry, categories, templates and explicit date confirmation.
  - Files: `apps/mobile/lib/features/ledger/presentation/entry_screen.dart`, `apps/mobile/lib/features/ledger/presentation/templates_screen.dart`, `apps/mobile/lib/features/ledger/presentation/date_confirmation.dart`, `apps/mobile/test/presentation/entry_test.dart`.
  - Depends: T025. Trace: FR-007, FR-008, FR-016, FR-020; ACC-04, ACC-06, ACC-12.
  - Verify / done: Test visible editable today/recent account, encrypted draft resume, template edit/dismiss and duplicate taps. Ambiguous pasted date requires a candidate choice before posting; test invalid/Buddhist Era dates. Done with labels/errors for both languages and no scheduled auto-posting or import/OCR feature.
  - Evidence (2026-10-11): host widget/service tests pass (704 total); independent UI review approved after 4 rounds. Left unchecked: open T005 device gate; no iOS runtime, physical device, or TalkBack/VoiceOver evidence.

- [ ] T027 [US2] Build filtered history and linked refund/reversal entry.
  - Files: `apps/mobile/lib/features/ledger/presentation/history_screen.dart`, `apps/mobile/lib/features/ledger/presentation/refund_editor.dart`, `apps/mobile/test/presentation/history_test.dart`.
  - Depends: T026. Trace: FR-007, FR-009, FR-017; ACC-04, ACC-08.
  - Verify / done: Test date/account/type/category filtering, revision cursor conflicts, refund linkage/remaining reversible amount and separate income/expense/refund/net labels. Done when summaries exclude opening/transfers/adjustments and unknown refund classification cannot silently become income.
  - Evidence (2026-10-11): host widget/service tests pass (704 total); independent UI review approved after 4 rounds. Left unchecked: open T005 device gate; no iOS runtime, physical device, or TalkBack/VoiceOver evidence.

- [ ] T028 [US2] Verify Story 2 independently with seeded accounts.
  - Files: `apps/mobile/integration_test/story_2_entries_test.dart`.
  - Depends: T027. Trace: FR-007, FR-008, FR-009, FR-018; ACC-02, ACC-04, ACC-08, ACC-10.
  - Verify / done: Seed Story 1 accounts via test fixture; post 300,000 bonus and 200 expense, verify 469,000 then 468,800, filter history and relaunch offline. Done with 200/1,000 refund net 800, unchanged balances from templates, one retried command and two intentional identical purchases preserved.
  - Evidence (2026-10-11): story integration test passes on Android emulators API 36 and API 24 (debug + profile, airplane mode) and iOS 18.6 simulator (debug) (`validation/automated.md`). Left unchecked: no physical-device or iOS 15 run; T005 gate open.

### Story 3 — Move money into investments without duplicate spending (P1)

- [ ] T029 [US3] Build DCA transfers, dated FX and incomplete endpoint resolution.
  - Files: `apps/mobile/lib/features/ledger/presentation/transfer_screen.dart`, `apps/mobile/lib/features/ledger/presentation/fx_editor.dart`, `apps/mobile/lib/features/ledger/presentation/untracked_transfer_review.dart`, `apps/mobile/test/presentation/transfer_test.dart`.
  - Depends: T028. Trace: FR-010, FR-011, FR-012, FR-013, FR-020; ACC-05, ACC-12.
  - Verify / done: Test paired amounts, separately labelled fee expense, manual dated FX evidence, same-account rejection and untracked linking/rebase confirmation. Done when missing evidence remains reviewable, principal is not spending and transfer preview explains selection changes without religious conclusions.
  - Evidence (2026-10-11): host widget/service tests pass (704 total); independent UI review approved after 4 rounds. Left unchecked: open T005 device gate; no iOS runtime, physical device, or TalkBack/VoiceOver evidence.

- [ ] T030 [US3] Verify Story 3 independently with seeded balances.
  - Files: `apps/mobile/integration_test/story_3_transfers_test.dart`.
  - Depends: T029. Trace: FR-010, FR-011, FR-012, FR-013, FR-018; ACC-05, ACC-08, ACC-10.
  - Verify / done: Seed 340,000 cash + 120,000 fund + 9,000 stocks; DCA 5,000 gives 335,000/125,000 and 469,000 total, fee 50 gives 334,950/468,950 total. Run cross-currency/untracked fixtures, correction/void and offline relaunch. Done with atomic balances and fees and no duplicate principal.
  - Evidence (2026-10-11): story integration test passes on Android emulators API 36 and API 24 (debug + profile, airplane mode) and iOS 18.6 simulator (debug) (`validation/automated.md`). Left unchecked: no physical-device or iOS 15 run; T005 gate open.

### Story 4 — Update values and reconcile discrepancies (P1)

- [ ] T031 [US4] Build valuation, reconciliation, sale and stale-selection review.
  - Files: `apps/mobile/lib/features/ledger/presentation/observation_screen.dart`, `apps/mobile/lib/features/ledger/presentation/sale_screen.dart`, `apps/mobile/lib/features/ledger/presentation/selection_review.dart`, `apps/mobile/test/presentation/observation_test.dart`.
  - Depends: T030. Trace: FR-013, FR-014, FR-015, FR-016; ACC-05, ACC-06, ACC-07.
  - Verify / done: Test absolute target versus delta, included/excluded same-day movements, known negative versus uncertain chronology messages, full/partial sales and reconfirmation. Done when missing coverage/removed value stays draft and specified amounts are never silently scaled or treated current.
  - Evidence (2026-10-11): host widget/service tests pass (704 total); independent UI review approved after 4 rounds. Left unchecked: open T005 device gate; no iOS runtime, physical device, or TalkBack/VoiceOver evidence.

- [ ] T032 [US4] Verify Story 4 independently with covered and uncertain observations.
  - Files: `apps/mobile/integration_test/story_4_observations_test.dart`.
  - Depends: T031. Trace: FR-013, FR-014, FR-015, FR-018; ACC-05, ACC-06, ACC-07, ACC-10.
  - Verify / done: Seed 125,000 fund; confirm 128,000 target including DCA for +3,000 adjustment. Run full/partial sale fixtures and uncertain coverage path, then relaunch. Done when target is not a deposit, gain is not income, unresolved state persists and stale contribution stays outside current subtotal.
  - Evidence (2026-10-11): story integration test passes on Android emulators API 36 and API 24 (debug + profile, airplane mode) and iOS 18.6 simulator (debug) (`validation/automated.md`). Left unchecked: no physical-device or iOS 15 run; T005 gate open.

### Story 5 — Correct mistakes without losing history (P1)

- [ ] T033 [US5] Build correction preview, audit history, archive and deletion/recovery screens.
  - Files: `apps/mobile/lib/features/ledger/presentation/correction_screen.dart`, `apps/mobile/lib/features/ledger/presentation/audit_screen.dart`, `apps/mobile/lib/features/ledger/presentation/dataset_settings_screen.dart`, `apps/mobile/test/presentation/correction_test.dart`.
  - Depends: T032. Trace: FR-015, FR-016, FR-017, FR-019, FR-020; ACC-06, ACC-07, ACC-10, ACC-11, ACC-12.
  - Verify / done: Test reason/effective-date edits, affected-period preview, stale preview reload, original revision visibility and account archive. Done when void/reversal/whole-dataset delete have distinct wording; confirmed unavailable reset is accessible without DB open and explains separate original photos/exports and irreversible local removal.
  - Evidence (2026-10-11): host widget/service tests pass (704 total); independent UI review approved after 4 rounds. Left unchecked: open T005 device gate; no iOS runtime, physical device, or TalkBack/VoiceOver evidence.

- [ ] T034 [US5] Verify Story 5 independently with seeded historical records.
  - Files: `apps/mobile/integration_test/story_5_corrections_test.dart`.
  - Depends: T033. Trace: FR-014, FR-015, FR-016, FR-017, FR-019; ACC-06, ACC-07, ACC-11.
  - Verify / done: Backdate/void an expense, revise selection/ownership, inspect original records and observation delta, change timezone and archive account. Done after offline relaunch with preserved effective dates, single-counted history, correct affected balances and no archived-balance disappearance.
  - Evidence (2026-10-11): story integration test passes on Android emulators API 36 and API 24 (debug + profile, airplane mode) and iOS 18.6 simulator (debug) (`validation/automated.md`). Left unchecked: no physical-device or iOS 15 run; T005 gate open.


## Phase 5 — Acceptance evidence and prototype handoff

- [ ] T035 Run all automated suites and offline lifecycle journeys.
  - Files: `apps/mobile/integration_test/ledger_lifecycle_test.dart`, `specs/002-core-ledger/validation/automated.md`.
  - Depends: T034. Trace: FR-001, FR-018, FR-020, FR-021; ACC-01, ACC-02, ACC-03, ACC-04, ACC-05, ACC-06, ACC-07, ACC-08, ACC-10, ACC-15.
  - Verify / done: Run quickstart format/analyze/unit/widget/generated-code checks and all integration tests on both platforms, minimum and current supported OS. Record build IDs/versions, command outputs and all five independent story results. Done with airplane-mode force-stop/reopen, no hidden dependencies and scope wording checks; failures remain open.
  - Evidence (2026-10-11): host quickstart clean (704 tests); all integration suites pass on Android API 36 and API 24 emulators (debug + profile, force-stop between lifecycle phases) and iOS 18.6 simulator (debug); release APK/AAB/unsigned Runner.app built (`validation/automated.md`). Open: physical devices, iOS 15, signed IPA, release-artifact journeys.

- [ ] T036 Revalidate final packaged privacy, storage and recovery on physical devices.
  - Files: `apps/mobile/integration_test/encrypted_storage_test.dart`, `apps/mobile/integration_test/dataset_deletion_test.dart`, `specs/002-core-ledger/validation/privacy.md`.
  - Depends: T035. Trace: FR-018, FR-019, FR-020; ACC-09, ACC-10, ACC-11.
  - Verify / done: Repeat Phase 1 inspection against final release packages, not only the spike. Capture labelled synthetic file/log/network/backup/restore results, background snapshots and every initialization/reset/delete interruption. Done with no leakage, no auto-reset, no false deletion success and no unverified simulator-only substitute for physical evidence.
  - Status (2026-10-11): not run — requires physical release-build devices. Procedure and scripts ready in `validation/device-runbook.md` and `apps/mobile/tool/device/`.

- [ ] T037 Complete Thai/English accessibility acceptance.
  - Files: `specs/002-core-ledger/validation/accessibility.md`, `apps/mobile/test/presentation/accessibility_test.dart`.
  - Depends: T036. Trace: FR-020; ACC-12.
  - Verify / done: Walk all five stories, errors, unavailable recovery and deletion with physical VoiceOver/TalkBack, maximum supported text scaling and both languages. Record devices/redacted screenshots. Done when labels, focus, error announcements, touch targets and non-color-only states work; pair widget regressions with any fixes.
  - Status (2026-10-11): protocol ready (`validation/accessibility.md`, `validation/thai-string-review.md`); not run — needs TalkBack/VoiceOver testers on devices, native Thai review, and a decision on screenshot capture under FLAG_SECURE.

- [ ] T038 Measure deterministic performance on the declared baseline.
  - Files: `apps/mobile/test/fixtures/performance_seed.dart`, `apps/mobile/integration_test/ledger_performance_test.dart`, `specs/002-core-ledger/validation/performance.md`.
  - Depends: T037. Trace: FR-005, FR-017, FR-018; ACC-14.
  - Verify / done: Use 50 accounts/10,000 logical operations with revision/movement counts on Pixel 6a Android 14 and iPhone 11 iOS 17, or a predeclared comparable/slower substitute. Release builds: 10 cold launches each<=2s; 5 replays each<=3s OR progress<=300ms and navigation<=300ms, complete<=30s. Record 30 warm reads/commits p95 targets300/500ms separately. Done with raw timing/thermal/build evidence and no baseline switch to hide failures.
  - Status (2026-10-11): early host/emulator probe within ACC-14 thresholds (`validation/performance.md`, labelled not baseline evidence). Open: declared baseline devices and a release-build seeding path for cold launches.

- [ ] T039 Prepare and run the consented synthetic usability study.
  - Files: `specs/002-core-ledger/validation/usability-protocol.md`, `specs/002-core-ledger/validation/usability-results.md`.
  - Depends: T038. Trace: FR-005, FR-008, FR-020, FR-021; ACC-13, ACC-15.
  - Verify / done: Predeclare script/rubric/device allocation, then recruit 10 intended users not builders, >=5 Thai-primary. Do not send recruitment messages without authorization. Record consent without financial data; identical onboarding then no coaching. Done when separately 8/10 correctly post expense<=15s and 8/10 explain totals/uncertainty/no eligibility verification; wrong/no/unfinished/coached attempts count failures. Missing participants or failed targets keep task open, never replace with developer assertions.
  - Status (2026-10-11): study pack ready (`validation/usability-protocol.md`, `validation/usability-results.md` NOT RUN); not run — needs recruitment approval and consented participants (decisions D-UX-0…10).

- [ ] T040 Publish the evidence-backed prototype handoff and outstanding gates.
  - Files: `specs/002-core-ledger/validation/README.md`, `specs/002-core-ledger/checklists/acceptance.md`, `specs/002-core-ledger/quickstart.md`, `specs/README.md`, `CLAUDE.md`.
  - Depends: T039. Trace: FR-001, FR-018, FR-020, FR-021; ACC-01, ACC-02, ACC-03, ACC-04, ACC-05, ACC-06, ACC-07, ACC-08, ACC-09, ACC-10, ACC-11, ACC-12, ACC-13, ACC-14, ACC-15.
  - Verify / done: Link passing evidence per ACC ID; record limitations and reproduce final commands. Done only when all required prototype checks pass. If blocked, record an incomplete handoff with open tasks and leave this task unchecked. Keep production policy/recovery/full-PRD gates separate; no implementation task implies store publication, market validation or scholar approval.
  - Status (2026-10-11): incomplete handoff recorded in `validation/README.md` (evidence per ACC, open tasks, limitations, commands, open decisions). Left unchecked per its done rule.

## Story delivery and coverage

| Story | Domain tasks | UI and independent device check | Observable result |
|---|---|---|---|
| US1 (P1) | T008–T009 | T023–T025 | Owned accounts, explicit selections and one counting representation; totals survive offline restart. |
| US2 (P1) | T010 | T026–T028 | Quick entries and drafts, linked refunds and correct filtered cash flow. |
| US3 (P1) | T011 | T029–T030 | Paired DCA transfers, fees and FX evidence without duplicated spending. |
| US4 (P1) | T012–T013 | T031–T032 | Absolute observations and sales with coverage review and stale selection handling. |
| US5 (P1) | T014 | T033–T034 | Auditable revisions, archive and scoped recovery/deletion. |

US1 after T025 is the first internal demo checkpoint, not a releasable full ledger. Each device story starts from a fresh deterministic fixture and runs without earlier story-screen interaction, while still sharing the tested foundation. Continue through every P1 story and Phase 5 for increment acceptance. No phase is optional.

| Acceptance | Primary implementation | Final evidence |
|---|---|---|
| ACC-01 | T002, T008, T022–T025 | T025, T035 |
| ACC-02 | T006, T008, T010, T023–T024 | T015, T025, T028, T035 |
| ACC-03 | T009, T018, T024 | T025, T035 |
| ACC-04 | T010, T018–T019, T026–T027 | T028, T035 |
| ACC-05 | T006, T011, T013, T017, T029, T031 | T030, T032, T035 |
| ACC-06 | T007, T012, T014, T018–T019, T026, T031, T033 | T032, T034, T035 |
| ACC-07 | T008, T014, T018, T024, T031, T033 | T032, T034, T035 |
| ACC-08 | T017, T019 | T021, T035 |
| ACC-09 | T003–T005, T016, T020 | T005, T036 |
| ACC-10 | T003–T005, T019–T022, T033 | T021, T035–T036 |
| ACC-11 | T005, T014, T020, T033 | T034, T036 |
| ACC-12 | T022–T024, T026, T029, T031, T033 | T037 |
| ACC-13 | T024, T026 | T039 |
| ACC-14 | T018 | T038 |
| ACC-15 | T022, T024 | T035, T039–T040 |

## Task-generation validation

Generation verifies document structure and coverage only: unique sequential IDs, resolved acyclic dependencies, all five story tags, FR-001–021 and ACC-01–15 coverage, explicit files/prerequisites/procedures, and no checked implementation tasks. Runtime results belong in the future validation files. The current task list contains 40 pending tasks; creating this file does not execute Spec Kit CLI commands or prove any implementation behavior.

Document checks passed on 2026-10-07: the ID/dependency/coverage checks above, relative Markdown links, byte-identical PRD copies, all 58 preserved PRD/application hashes and `git diff --check`. No Flutter build or runtime acceptance was executed during task generation.
