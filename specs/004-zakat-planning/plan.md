# Implementation plan: Zakat planning (provisional)

**Date:** 2026-10-17 | **Feature:** 004-zakat-planning | **Branch:** `002-core-ledger` (no new branch created)

**Input:** [specification](spec.md), [data model](data-model.md), [contracts](contracts/planning.md), [PRD](../PRD.md), [constitution](../../.specify/memory/constitution.md), [002 plan](../002-core-ledger/plan.md), [002 data model](../002-core-ledger/data-model.md), [003 plan](../003-zakat-policy/plan.md), [005 data model](../005-capture-recovery/data-model.md).
**Status:** Planning document. No Dart code exists for this feature. The policy is UNAPPROVED. No scholar review, runtime acceptance or production readiness is claimed.

## Summary

Connect the 002 ledger to the 003 provisional policy domain and give the user a planning section:
1. A pure adapter turns one ledger revision into the 003 policy input.
2. A planning service evaluates it, keeps benchmark prices, start-date assertions, immutable estimate snapshots and payments, and writes through receipts and one transaction per command, like `LedgerService`.
3. Thai/English screens show the timeline, comparisons, anniversary review, saved estimates and payments, always with the provisional labels.
4. 002's release-scope test is updated on purpose so that planning wording is allowed only inside this feature.

## Technical context

| Concern | Decision |
|---|---|
| Language / SDK | Dart and Flutter in `apps/mobile`, pinned in [002 toolchain](../002-core-ledger/validation/toolchain.md). |
| Dependencies | None added (user decision 2026-10-17). SDK, Drift and `intl` as already authorized. `Isolate.run` from the SDK for off-UI evaluation. SHA-256 is in-repo (D-10). |
| Policy domain | 003 `features/zakat/domain/` exactly as its plan defines it: `PolicyVersion`/`provisional2026_1`, `hijri_calendar.dart` (`gregorianToJdn`, `jdnToHijri`, `hijriToJdn`, `anniversaryOf`, supported range), `benchmark.dart` (`BenchmarkPrice`, `thresholdOn`), `selected_base.dart`, `policy_input.dart`, `hawl_evaluator.dart`, `zakat_estimate.dart`, `policy_result.dart`. This feature does not change those files; a needed change is raised against 003. |
| Storage | The same encrypted Drift database and single DB owner as 002. One additive migration step (proposed schema v2; ordering rule in [data-model.md](data-model.md#schema-version-ordering)). |
| UI | Same pattern as 002: Material, `ChangeNotifier` view models, `ListenableBuilder`, `Navigator`, explicit constructor injection, Thai/English ARB. |
| Tests | Test-first host suites: pure domain, real encrypted DB files (macOS host `libsqlite3mc.dylib` as in 002), service contracts, widget tests, fixture runs through `LedgerService`. Emulator, accessibility, Thai review and usability runs are deferred tasks. |
| Device evidence | Deferred (user decision 2026-10-17). Emulator/simulator runs substitute devices for the prototype and are labelled emulator-substituted. |
| Scale | 002 reference fixture: 50 accounts, 10,000 operations. Engineering target: evaluation for one as-of date within 3 s on the host, or a visible updating state (PRD §7 recalculation). Measured on host only in this increment. |

## Constitution check

| Principle | Design evidence | Remaining acceptance |
|---|---|---|
| I. Personal bookkeeping first | Planning reads the ledger and never blocks it. Investments stay planning estimates (D-01). No unrestricted asset category. | Product decision on AGENTS.md vs PRD (D-01). |
| II. Records on device | Encrypted DB only; no network; no notifications; no planning content in logs. | Emulator privacy inspection (deferred). |
| III. Explicit, reproducible history | Exact rationals, explicit unknowns, no zero fallback. Snapshots keep canonical inputs, digest, policy and convention IDs. Planning keeps no second balance or selection store. | Fault injection and reproducibility suites. |
| IV. Reviewed policy governs conclusions | Policy is UNAPPROVED; results are provisional; the availability guard allows results only in the synthetic-data prototype or under an approved version. Toggles and transfers never reset a hawl (003). User assertions stay separate from inference. Saved snapshots and payments are never erased. | **Scholar approval (003 T003, ACC-18)** before any non-provisional result. |
| V. Honest interactions | Non-dismissible provisional banner on every planning screen; "Based on the assets and amounts you selected."; never "you owe"; missing and stale items next to totals. | Accessibility and native Thai review (deferred). |
| Delivery boundaries | Calendar conversion and policy execution stay in 003; assessment and explanation in 004; reports and backup in 005 through ports. | — |

**Recorded deviations.**
1. PRD step 3 asks for implementation "against approved fixtures". None exist. This feature uses the proposed 003 fixtures and labels every result provisional.
2. 002 ACC-15 / FR-021 forbid nisab/hawl/due wording and status in the app. This feature changes the release-scope test on purpose (D-13) for the planning namespace only. 002 ledger screens still show no status. The change needs an independent review (T024).

No other constitution exception is proposed.

## Project structure

Planned files. They are not created by this planning step.

```text
apps/mobile/
  lib/core/crypto/sha256.dart                      # shared with 005 T002 (D-10); created by whichever lands first
  lib/features/ledger/application/ledger_history.dart   # read-only history read model (new, 002 extension)
  lib/features/ledger/data/ledger_queries.dart     # + readHistorySnapshot query (read-only)
  lib/features/ledger/data/ledger_database.dart    # + planning tables (Drift), schema step
  lib/features/ledger/data/migrations.dart         # + planning step and triggers
  lib/features/ledger/data/ledger_repository.dart  # + in-transaction submit used by the combined command
  lib/features/zakat/
    domain/                                        # 003 files, unchanged by this feature
    application/
      policy_input_assembler.dart                  # ledger history → 003 input; input issues
      planning_models.dart                         # commands, views, PlanningDate, issue codes, display rule
      benchmark_records.dart                       # record validation → 003 BenchmarkPrice
      start_assertions.dart                        # assertion rules and evaluator input
      anniversary_review.dart                      # as-of-anniversary itemisation
      snapshots.dart                               # snapshot builder, canonical inputs, digest, revision causes
      payments.dart                                # payment, link and allocation rules
      planning_availability.dart                   # release-active guard
      planning_service.dart                        # ZakatPlanningService
      evaluation_runner.dart                       # revision-bound, off-UI evaluation
      planning_ports.dart                          # PaymentHistorySource, AssessmentReportSource
    data/
      planning_repository.dart                     # receipts, planning revision, combined transaction
      planning_queries.dart
      planning_sources.dart                        # port adapters
    presentation/
      planning_scaffold.dart                       # PlanningScaffold + ProvisionalBanner
      planning_home_screen.dart  timeline_screen.dart  benchmark_screen.dart
      scope_history_screen.dart  start_date_screen.dart  anniversary_review_screen.dart
      snapshots_screen.dart  payments_screen.dart
      planning_view_models.dart  planning_text.dart  # issue/reason code → ARB
  lib/app/routes.dart  lib/app/dependencies.dart   # /zakat-planning/... routes, wiring
  lib/features/ledger/presentation/overview_screen.dart  # entry tile only (no planning terms)
  lib/l10n/app_en.arb  lib/l10n/app_th.arb         # zakatPlanning* keys; revised noCalculationNotice
  test/release_scope_test.dart                     # deliberate update (D-13)
  test/zakat/  test/data/  test/presentation/  test/fixtures/
specs/004-zakat-planning/
  spec.md  plan.md  data-model.md  contracts/planning.md  tasks.md
  validation/                                      # created by tasks
```

## Design

### Ledger history read model

The adapter needs every confirmed fact up to `E` at one revision. 002 exposes balances (`readLedgerView`), history pages (`queryHistory`) and single operations (`readOperation`), but not one consistent dated export. Add a read-only `LedgerService.readHistorySnapshot({required CalendarDate asOf})` backed by one read transaction in `ledger_queries.dart`. It returns an immutable `LedgerHistorySnapshot`:
- the ledger revision it was read at;
- accounts with type, currency and archive state;
- active operation revisions with movements, kinds, roles, effective-date evidence, transfer details and revision counts;
- confirmed observations with the replay-derived adjustments (`LedgerReplay`), so valuation targets are replacements, not additions;
- selection revisions and fingerprints;
- aggregation groups and dated representations;
- active FX evidence;
- open 002 review items per account and date.

No schema change and no write. This is the only 002 code change outside the schema step, the combined-transaction hook and the overview entry tile.

### Adapter and evaluation

`PolicyInputAssembler.assemble(snapshot, planningState, asOf)` applies the mapping in [data-model.md](data-model.md#operation-kind-mapping) and returns `(PolicyInput, List<PlanningInputIssue>)`. It is pure and deterministic: input order and IDs do not change the output (tested with shuffled input).

`PolicyEvaluator` calls the 003 evaluation entry point with that input and `provisional2026_1`. `PlanningEvaluation` combines the 003 `PolicyResult`, the input issues and the display-status rule.

`EvaluationRunner` follows the 002 `ProjectionRunner` idea:
- Key: `(ledgerRevision, planningRevision, policyId, asOf)`.
- On a revision change, keep the previous view and mark it `updating`; start a new run with `Isolate.run`.
- Publish only if the key is still current when the run ends; otherwise discard and run again.
- An exception becomes `unavailable(evaluationFailed)`. No retry loop.

### Benchmark prices

Entry fields: date (002 date entry, Buddhist Era handled by 002), unit (`fineGram` per gram fine gold, or `thaiBar965` per baht-weight 96.5% bar), price, source. The unit table is read from the 003 domain's units, and its mass and purity are copied into the row. The threshold preview uses 003 `thresholdOn` for the entered date, so the user sees the derived nisab before saving. Corrections are `replaceBenchmarkPrice` or `retireBenchmarkPrice`, each with a reason.

### Start-date assertions

`assertStartDate` validates the kind and range (`start ≤ end ≤ today`, inside the 003 range), converts a Hijri entry with `hijriToJdn` and `jdnToGregorian`, and records both forms and the convention ID. Only an active `exactDate` assertion reaches the evaluator. A range produces a provisional anniversary window with `anniversaryOf` on both ends (display only, D-05). The system-inferred start from the evaluator is shown next to the assertion, never merged with it.

### Anniversary review and snapshots

`AnniversaryReview` re-runs the evaluation with `E = A` (the anniversary) on the current revisions and itemises the 003 contributions at `A`. For every included investment, it checks for a 002 valuation dated `A`; if there is none, it raises `anniversaryValueUnconfirmed` with two actions:
- "Record a value for this date" opens the 002 observation screen with the date prefilled; the ledger write changes the revision and the review recomputes;
- "Use the recorded value" stores a `userConfirmed` confirmation in the snapshot preview.

`SnapshotBuilder` produces the rows in [data-model.md](data-model.md#assessment_snapshots), the canonical `inputs_encoding` (002 `canonicalEncode`) and the SHA-256 digest. `previewSnapshot` returns exactly what `saveSnapshot` will write. `saveSnapshot` carries the expected ledger and planning revisions; a stale ledger revision returns `conflict(staleRevision)`.

`RevisionNotices` re-evaluate each saved anniversary on current inputs and classify the differences by cause (data model). They never write.

### Payments

`recordPayment` stores a declaration. The ledger link choices:
- `none`: no balance effect; labelled "Not reflected in your balances".
- `existingExpense`: the user picks a confirmed 002 expense in the same currency; the service rejects an expense already linked to another confirmed payment.
- `createdExpense`: `submitPaymentWithExpense` posts a 002 `postExpense` command and the payment in one transaction.

`allocatePayment` checks the same currency, the remaining unallocated amount of the payment and the snapshot's `amount_kind ≠ none`. A payment dated before the snapshot's anniversary is allowed only with an explicit confirmation and carries `advancePayment` (DEB-03). "Remaining after your allocations" follows data-model invariant 8.

### Repository and the combined transaction

`PlanningRepository` runs on the 002 DB owner. Its `submit` mirrors `LedgerRepository.submit`: receipt-first lookup, expected revision, rows, receipt, revision bump, all in one Drift transaction.

For the combined command, add to `LedgerRepository` an entry point that runs the existing receipt-first check, planner and writes **inside a transaction opened by the caller**, rather than opening its own. `PlanningRepository.submitCombined` opens one transaction, calls it, then writes the planning rows and receipt. Check the pinned Drift version's nested-transaction behaviour at implementation time; never commit the two parts separately. Fault injection covers every boundary (ACC-10).

### Migration

Add the planning tables to `ledger_database.dart` and one step to `LedgerMigrationPlan`, bump `targetVersion`, add the new triggers to the creation path and to the `beforeOpen` trigger check. Fresh creation builds the latest schema (`createAll`), as 002 does. Test:
- fresh creation at the new version;
- upgrade from a real v1 database fixture created by the current code with synthetic rows in every 002 table, preserving rows, triggers and constraints with `foreign_key_check` clean;
- injected failure mid-step rolling back to an openable v1;
- `planning_meta` inserted with revision 0 in the step.

If 005 has landed first, the fixture is the 005 schema and the test also runs v1 → latest (ordering rule 3).

### Presentation and wording

Routes: `/zakat-planning`, `/zakat-planning/timeline`, `/zakat-planning/prices`, `/zakat-planning/scope`, `/zakat-planning/start-date`, `/zakat-planning/review`, `/zakat-planning/estimates`, `/zakat-planning/payments`. No route contains a forbidden term, so the 002 route rule stays unchanged.

Every planning screen is built with `PlanningScaffold`, which always renders `ProvisionalBanner` with three ARB strings:
- `zakatPlanningSelectedScopeLabel`: "Based on the assets and amounts you selected."
- `zakatPlanningProvisionalLabel`: "Provisional planning estimate — not a ruling and not a certified obligation."
- `zakatPlanningUnapprovedPolicyLabel`: "Policy {policyId}: not approved by a qualified Shafi'i reviewer."

Status text uses the PRD's three indicators. `dueProvisional` reads "Provisional estimate"; `needsReview` reads "Needs review"; the anniversary task reads "Anniversary reached—review values". Amounts never appear with "you owe", "pay now" or "due". Hijri dates are shown with the month name and the convention ID in a details row.

The ledger overview gets one entry tile (`zakatPlanningEntryTitle`, `zakatPlanningEntrySubtitle`) with no planning terms. The 002 string `noCalculationNotice` is revised so it stays true, for example: "Ledger screens only record money you enter. Zakat planning shows provisional estimates under an unapproved policy and does not decide what is zakatable."

### Release-scope test update (D-13)

The update is written test-first and reviewed independently (T024). The updated `test/release_scope_test.dart` asserts:

1. **Unchanged global rule.** Every ARB key that does not start with `zakatPlanning`, its value, and every route still fail on the existing `_forbiddenWording`.
2. **Planning terms only in the namespace.** Define `_planningTerms` as the exact planning subset of the current regex: `nisab|hawl|haul|นิศอบ|นิสาบ|ฮาวล์|ฮัวล์|ครบรอบ`. Keys starting with `zakatPlanning` may match `_planningTerms` and nothing else from `_forbiddenWording` (no `zakat due`, `is due`, `due date`, `eligib`, login or password wording).
3. **No obligation claims.** No `zakatPlanning` value matches `_obligationClaims` (English: `you owe|owed|must pay|pay now|settled|accepted by|certified|obligation`; Thai equivalents fixed by the task and checked by the native reviewer), except the three label keys, which must equal their approved texts exactly.
4. **Labels present.** Both ARB files contain the three label keys with non-empty values; the English values equal the texts above.
5. **Namespace confined to planning presentation.** Outside `lib/features/zakat/presentation/`, no Dart file references a `zakatPlanning` getter, except `zakatPlanningEntryTitle` and `zakatPlanningEntrySubtitle` in `lib/features/ledger/presentation/overview_screen.dart`; those two values must not match `_planningTerms`.
6. **Banner on every planning screen.** Every `*_screen.dart` under `lib/features/zakat/presentation/` contains `PlanningScaffold(` and no direct `Scaffold(`; `planning_scaffold.dart` renders `ProvisionalBanner`.
7. **Routes.** Every `/zakat-planning` route maps to a screen in that directory.

Widget tests in `test/presentation/zakat_planning_test.dart` pump every planning route in English and Thai and find all three label texts (ACC-13). Static checks in the release-scope test cannot prove rendering; the widget tests do.

## Delivery phases

### Phase 1 — Prerequisites and gates

- **What:** Confirm that the 003 domain matches its plan (its T010–T012 evidence). Record the API used and any gap. Record the deferred gates.
- **Verification:** Document and analyzer checks only.
- **Avoid:** Starting the adapter against an unbuilt 003 API, or editing 003 files.

### Phase 2 — Pure planning domain

- **What:** History read model, adapter, benchmark and assertion rules, evaluation composition, anniversary review, snapshot builder and digest, payments. Tests first.
- **Verification:** Host unit tests per module; all 003 fixtures expressed as ledger histories.
- **Avoid:** Zero for unknown, today's balance at a past anniversary, inferring order from IDs, writing selections or balances.

### Phase 3 — Persistence and service

- **What:** Migration, repository, combined transaction, service, evaluation runner, ports.
- **Verification:** Real encrypted DB tests, migration from a real prior-schema fixture, fault injection, contract tests.
- **Avoid:** Separate commits for the payment and its expense, destructive fallback, publishing stale evaluations.

### Phase 4 — Presentation and wording

- **What:** Release-scope test update first, then the scaffold and banner, ARB keys, screens and story checks.
- **Verification:** Updated release-scope test, widget tests in both languages, story suites through the service.
- **Avoid:** Planning terms on ledger screens, dismissible labels, colour-only status.

### Phase 5 — Verification and handoff

- **What:** Host gate, independent review of the release-scope change, deferred emulator/accessibility/usability tasks, incomplete handoff.
- **Avoid:** Claiming scholar approval, real-data readiness or device evidence that does not exist.

## Requirement-to-verification map

| Requirements | Coverage |
|---|---|
| FR-001 | T013 availability guard; T015–T016 wording, scaffold and banner (ACC-13); T002 deferred enablement |
| FR-002, FR-026 | T003–T004 read model and adapter (ACC-01); T022 fixtures through the ledger (ACC-03) |
| FR-003, FR-005 | T003–T004; T018 scope history and FX links |
| FR-004, FR-006 | T005 benchmark records (ACC-02); T017–T018 |
| FR-007, FR-008 | T007 evaluation composition; T016–T017 (ACC-03) |
| FR-009, FR-010 | T006 assertions (ACC-04); T019 |
| FR-011 | T013 runner and service (ACC-05); T017 |
| FR-012, FR-013 | T008 anniversary review (ACC-06); T020 |
| FR-014–016 | T009 snapshots; T012 repository (ACC-07, ACC-08); T020 |
| FR-017–019 | T010 payments; T012 combined transaction (ACC-09, ACC-10); T021; T028 blocked attachments |
| FR-020 | T012 repository (ACC-10); T013 |
| FR-021 | T011 migration (ACC-11) |
| FR-022 | T014 ports (ACC-12) |
| FR-023 | T015 release-scope update; T016–T021 (ACC-13); T024 independent review |
| FR-024 | T023 host gate (ACC-14); T025 deferred emulator privacy inspection |
| FR-025 | T016–T021 semantics tests; T026 deferred accessibility |
| ACC-15–18 | T025–T027 deferred tasks; T002 with 003 T003 |

## Open gates

- **Scholar approval (003 T003, ACC-18):** deferred human gate. Without it, results stay provisional and the availability guard keeps planning to the synthetic-data prototype.
- **Price/FX provider (003 T002):** deferred. User-entered prices only.
- **Scope reconciliation (D-01):** product owner.
- **Release-scope change (D-13):** independent review (T024) and product-owner sign-off.
- **Schema ordering (D-02):** confirmed at landing.
- **005 attachments:** payment receipts blocked until the `attachments` table exists (T028).
- **Device, accessibility, Thai and usability validation (D-15):** deferred.

No market demand, scholar approval or release readiness is established by this plan.
