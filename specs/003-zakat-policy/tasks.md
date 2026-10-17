# Tasks: Provisional Zakat calculation policy and domain

**Feature:** 003-zakat-policy
**Generated:** 2026-10-17
**Status:** Host domain built (2026-10-17). T004 to T012 are checked on host evidence ([validation/domain.md](validation/domain.md)). T001, T002, T003, and T013 stay unchecked. The policy remains **UNAPPROVED**. T002 and T003 are deferred human/product gates; they stay unchecked in this increment by design. User decision 2026-10-17: device/human validation is deferred, and host tests are required.

**Inputs:** [Specification](spec.md), [plan](plan.md), [policy provisional-2026.1](policy/provisional-2026.1.md), [fixtures](policy/fixtures.md), [fixtures.json](policy/fixtures.json), [002 data model](../002-core-ledger/data-model.md), [constitution](../../.specify/memory/constitution.md).

This backlog implements a pure-Dart, host-tested domain that executes the **unapproved** policy `provisional-2026.1` against synthetic fixtures. It does not implement:
- UI, ARB strings, or routes;
- persistence;
- the 002 ledger adapter;
- reminders, payments allocation, or reports;
- public data feeds.

No dependency is added. Nothing here establishes scholarly approval. No task authorizes showing a nisab, hawl, or due status in the app (002 FR-021 remains in force).

Paths are relative to `izakat-thailand/`. Run Dart commands from `apps/mobile/` as described in [002 quickstart](../002-core-ledger/quickstart.md); individual suites run with `flutter test <listed test path>`. FR and ACC IDs refer to this feature's [spec](spec.md). Rule IDs (for example HWL-04) refer to the policy. Fixture IDs (FX-nn) refer to `fixtures.json`, which is the single source for expected values. Tests read it from `../../specs/003-zakat-policy/policy/fixtures.json`; it is never copied.

## Execution and dependency rules

Follow Phase 1 → 2 → 3 → 4. The `Depends` line is the explicit task DAG. Default execution is serial; no `[P]` flags are assigned because the domain files share types.

Mark a task complete only after its stated procedure passes and its evidence is recorded in `specs/003-zakat-policy/validation/`. Write the listed failing tests from the fixtures before the behaviour. A failed check needs a focused fix and a rerun. Never edit `fixtures.json` to make code pass. If a fixture is wrong, record the defect, correct the document and JSON together with an explanation, and re-verify the arithmetic independently.

**Deferred tasks** need a scholar, the product owner, or licensing evidence. They remain unchecked until that evidence exists, and they do not block the host-only domain tasks. They do block any non-provisional use. Task execution does not authorize commit, push, or publication.

## Phase 1 — Policy documents and gates

- [ ] T001 Record an independent review of the provisional policy and fixtures.
  - Files: `specs/003-zakat-policy/validation/policy-review.md`.
  - Depends: none. Trace: FR-001, FR-014; ACC-01.
  - Verify / done:
    1. A reviewer who did not author the documents confirms that:
       - every PRD §3 bullet maps to rule IDs;
       - each rule has proposed behaviour, alternatives, references, and OPEN status;
       - the header shows UNAPPROVED, reviewer none, approval none, and the no-certification statement;
       - no URL appears beyond those in the PRD, and missing passages say "reference needed".
    2. Independently recompute every Hijri date pair, threshold, base, and amount in `fixtures.json` with the CAL-01 formulas.
    3. Check that `fixtures.md` matches the JSON, and run `git diff --check`.
    4. Done when the review is recorded with findings resolved or listed. Engineering review is not religious approval.
  - Status (2026-10-17): drafted by the author. The author's own cross-check found all 115 date pairs, thresholds, and amounts consistent. An independent review has not been done.
  - Note (2026-10-17): the T011 runner found one defect the author's cross-check missed. The FX-14 base on 2026-03-15 is 34,000,000, not 34,500,000. Both files were corrected with a note (`validation/domain.md`). The host tests recompute all 115 date pairs, the `fixtures.md` date table, the thresholds, the bases, and the amounts. That is engineering evidence, not the required independent review. Left unchecked: the document review in step 1 has not been done.
  - Review (2026-10-17): an independent engineering review of the 003 domain, by a reviewer who did not author it, reported 1 HIGH, 4 MEDIUM, and 9 LOW code findings plus 1 documentation finding. All were resolved test-first; the findings, fixes, and regression tests are listed in `validation/domain.md`, "Independent domain review (2026-10-17)".
    - Documentation finding: the 003 documents cite "PRD v1.1", which exists only as an uncommitted working-tree change to `specs/PRD.md`. Resolved by recording the dependency in `spec.md` and the policy header: written against PRD v1.1, working-tree sha256 `e169c28e36faefa685fa55f0ed4b0596a27878a0785875e940bfa12336ece82d` (uncommitted as of 2026-10-17). The PRD itself was not committed or edited.
    - Policy and fixture changes from the resolutions: OWN-07 added; HWL-03, HWL-04, HWL-09, SCO-01, FXR-02, NIS-06, CHR-01, RES-01 (three new reason codes), and EVAL steps 1, 2 and 6 changed, all marked OPEN; FX-16 variant 1 (dipping order) added; per-point reasons and assessment `hawlStart`, `evidence`, `reasons`, and `receipts` added to `fixtures.json` and checked by the runner. No published `expected` or `expectedTimeline` value changed.
    - Decision: **left unchecked.** The review examined the domain code and reproduced its behaviour; it is not recorded as the step 1 document review (it does not confirm, rule by rule, the PRD §3 mapping, the four fields and OPEN status, the header, and the URL and "reference needed" checks), it did not independently recompute every fixture value (step 2), and `validation/policy-review.md` does not exist. The resolutions also changed the policy text and the fixtures, so those changes need the same independent document review before T001 can be ticked.

- [ ] T002 [DEFERRED — product/licensing gate] Decide the benchmark price and FX data source.
  - Files: `specs/003-zakat-policy/validation/provider-decision.md`.
  - Depends: T001. Trace: FR-006, FR-007; NIS-04, FXR-01; open decisions D-POL-02, D-POL-03.
  - Verify / done: Record the candidate providers, licensing terms, historical coverage, unit/purity definitions (for example the 96.5% baht-weight bar), freshness limits, and how the data reaches the device as public reference data without uploading financial data. Done only with a product-owner decision and licensing evidence. **Stays unchecked in this increment.** The prototype uses user-entered or synthetic prices only.
  - Left unchecked (2026-10-17): deferred product/licensing gate. No provider decision or licensing evidence exists.

- [ ] T003 [DEFERRED — scholarly gate] Obtain qualified Shafi'i review and approval of a policy version and fixtures.
  - Files: `specs/003-zakat-policy/policy/<approved-version>.md`, `specs/003-zakat-policy/policy/fixtures.json` (new approved version, with the old one retained), `specs/003-zakat-policy/validation/policy-approval.md`.
  - Depends: T001. Trace: FR-001, FR-002; ACC-09; PRD §3, §8 release requirement 1, §9.
  - Verify / done:
    1. A named qualified Shafi'i reviewer records the following per rule ID: approve, change, or reject, with references.
    2. The reviewer settles the open decisions: D-POL-01 and D-POL-03 to D-POL-10.
    3. The reviewer approves the fixture set.
    4. A new policy version is issued. `provisional-2026.1` stays unchanged as history.
    5. Done only with the signed approval record. **Stays unchecked in this increment.** Engineering acceptance never substitutes for it.
  - Left unchecked (2026-10-17): deferred scholarly gate. No reviewer, record, or approved version exists. ACC-09 is open.

## Phase 2 — Calendar and policy model

- [x] T004 Implement the tabular Hijri calendar.
  - Files: `apps/mobile/lib/features/zakat/domain/hijri_calendar.dart`, `apps/mobile/test/zakat/hijri_calendar_test.dart`.
  - Depends: T001. Trace: FR-003, FR-004, FR-005; ACC-02; CAL-01–05, HWL-07.
  - Verify / done: Write failing tests first.
    - Round-trip and day-to-day continuity for every Gregorian day from 1900-01-01 to 2199-12-31.
    - Cross-check `gregorianToJdn` against `DateTime.utc` epoch-day arithmetic (+2440588).
    - Leap years 1442, 1445, 1447, 1450… within one 30-year cycle.
    - JDN 1948440 is 1 Muharram 1 AH and a Friday.
    - Every Gregorian/Hijri pair in `fixtures.json`.
    - FX-12: 2026-06-16 is 1447-12-30, its anniversary is 1448-12-29 = 2027-06-05, and the negative checks 2027-06-16 and 2027-06-06 are not produced.
    - Out-of-range dates return a typed failure.

    Done when the tests pass and the file imports only `dart:core` and `core/time/effective_date.dart`.
  - Evidence (2026-10-17): host `flutter test test/zakat/hijri_calendar_test.dart` 14/14 (written failing first). Covers the full 1900–2199 round trip with the `DateTime.utc` cross-check, the leap cycle, the epoch Friday, all 115 fixture pairs and the `fixtures.md` table, FX-12 clamping and negative checks, and the typed out-of-range failure. The file imports only `core/time/effective_date.dart` (`validation/domain.md`). Dependency T001 (independent review) is still open; implemented ahead of it per the 2026-10-17 host-test decision.

- [x] T005 Implement versioned policy model and certification guard.
  - Files: `apps/mobile/lib/features/zakat/domain/policy_version.dart`, `apps/mobile/lib/features/zakat/domain/policy_result.dart`, `apps/mobile/test/zakat/policy_test.dart`.
  - Depends: T004. Trace: FR-002, FR-013; ACC-07; policy header, RES-01–03.
  - Verify / done: Test that:
    - `provisional2026_1` has status unapproved, no approval record, the parameters listed in `fixtures.json` `parameters`, and convention `tabular-civil-2026.1`;
    - constructing an approved version without a complete record fails;
    - every result exposes `policyId`, `policyStatus`, `isCertified == false`, and the label keys;
    - status, evidence, and reason enums exactly match RES-01 and `fixtures.json` `statusValues`/`evidenceValues`.

    Done when no public API can produce a certified result under an unapproved version.
  - Evidence (2026-10-17): host `flutter test test/zakat/policy_test.dart` 10/10. `provisional2026_1` is unapproved with no record and its parameters equal the JSON. An approved version without a complete record throws. `isCertified` is false on every result and assessment. The enums match RES-01 and the JSON (`validation/domain.md`). Dependency T001 (independent review) is still open; implemented ahead of it per the 2026-10-17 host-test decision.

## Phase 3 — Threshold, base, hawl and estimate

- [x] T006 Implement dated benchmark records and the ceiling threshold.
  - Files: `apps/mobile/lib/features/zakat/domain/benchmark.dart`, `apps/mobile/test/zakat/nisab_test.dart`.
  - Depends: T005. Trace: FR-006; ACC-03; NIS-01–06.
  - Verify / done: Test:
    - 400000 per `fineGram` gives 34000000; 420000 gives 35700000.
    - The `thaiBar965` quote 5897000 gives the exact ratio 25062250000000/735523 and the ceiling 34074054.
    - Base 34074053 is below and 34074054 meets (FX-13).
    - The 30-day window: the latest price on or before the date applies; a price aged 30 days is valid, and one aged 31 days gives `missingBenchmark`.
    - A future-dated price is ignored.
    - Invalid purity or mass is rejected.

    Done with exact `BigInt`/`Ratio` results and no `double`.
  - Evidence (2026-10-17): host `flutter test test/zakat/nisab_test.dart` 10/10. Covers 34,000,000 and 35,700,000, the exact `25062250000000/735523` with ceiling 34,074,054 and the one-satang boundary, the 30/31-day window, future prices ignored, and invalid mass, purity, price, or currency rejected. `BigInt`/`Ratio` only (`validation/domain.md`). Dependency T001 (independent review) is still open; implemented ahead of it per the 2026-10-17 host-test decision.

- [x] T007 Implement selected-base assembly with FX and selection states.
  - Files: `apps/mobile/lib/features/zakat/domain/selected_base.dart`, `apps/mobile/test/zakat/selected_base_test.dart`.
  - Depends: T006. Trace: FR-007, FR-010; ACC-03; SCO-01–03, OWN-01–06, FXR-01–02, INV-02.
  - Verify / done: Test that:
    - Full, specified (fresh), and excluded contribute as defined.
    - Undecided gives `undecidedSelection` and stale specified gives `staleSelection`, with a known subtotal that is never called a base.
    - FX-11: a zero USD contribution needs no rate; 150000 USD minor with no same-date rate gives `missingFxRate`, known subtotal 30000000, and the unconverted amount listed. With a rate of 3500/100 the contribution is 5250000.
    - Restricted or disputed flags give `restrictedOrDisputed`.
    - Investment sensitivity follows FX-14.
    - A selection before its effective date is not applied.

    Done when unknown never becomes zero and different currencies are never summed directly.
  - Evidence (2026-10-17): host `flutter test test/zakat/selected_base_test.dart` 14/14. Covers the selection modes, `undecidedSelection` and `staleSelection` with a known subtotal, FX-11 (zero needs no rate, `missingFxRate`, 5,250,000), per-contribution rounding, investment and restricted sensitivity, FX-14, and SCO-03 (`validation/domain.md`). Dependency T001 (independent review) is still open; implemented ahead of it per the 2026-10-17 host-test decision.

- [x] T008 Implement policy input validation and the evaluation-point timeline.
  - Files: `apps/mobile/lib/features/zakat/domain/policy_input.dart`, `apps/mobile/lib/features/zakat/domain/hawl_evaluator.dart`, `apps/mobile/test/zakat/hawl_test.dart`.
  - Depends: T007. Trace: FR-008, FR-009; ACC-04; NIS-05, CHR-01, EVAL steps 1–4.
  - Verify / done: Test that:
    - the input rejects unknown accounts, currency mismatches, events after the as-of date, and duplicate IDs;
    - evaluation points include event, selection, benchmark, and as-of dates, plus anniversaries as they are reached;
    - closing balances replay correctly, including the FX-14 transfer and the valuation target treated as a replacement, not an addition;
    - FX-16: `B_min = 33000000` for date-only movements of unknown order, and the instant-ordered variant gives the sequence [36000000, 38000000, 35000000];
    - per-point base, threshold, and classification equal `expectedTimeline` for FX-01 to FX-16.

    Done when the timelines match exactly and do not depend on input ID order. Shuffle the input order in the test.
  - Evidence (2026-10-17): host `flutter test test/zakat/hawl_test.dart` 31/31 (T008 and T009). Covers the input rejections, evaluation points including anniversaries, the FX-14 replay with the valuation as a replacement, FX-16 `B_min` 33,000,000 and its instant sequence, and every fixture timeline matched under 5 shuffled input orders (`validation/domain.md`). Dependency T001 (independent review) is still open; implemented ahead of it per the 2026-10-17 host-test decision.

- [x] T009 Implement the cause test and hawl state machine.
  - Files: `apps/mobile/lib/features/zakat/domain/hawl_evaluator.dart`, `apps/mobile/test/zakat/hawl_test.dart`.
  - Depends: T008. Trace: FR-008, FR-009, FR-010; ACC-04; HWL-01–09, SCO-02, MIX-02–03, THR-01–02, INV-02, EVAL steps 5–7.
  - Verify / done: Test these fixtures:
    - FX-02, FX-04, and FX-13: supported start.
    - FX-05: `startUnknown`, plus the user-attested variant with a 2026-11-10 anniversary, and `assertionConflict` when a later recorded below-nisab point contradicts the assertion.
    - FX-06: interruption on 2025-06-15, a new start on 2025-08-01, and the old anniversary abandoned.
    - FX-10: `benchmarkOnlyCrossing`.
    - FX-14: `declaredInvestment`.
    - FX-15: `scopeChangeOnly`.
    - FX-16: `chronologyUnknown`.

    Also test that review is sticky after a later supported crossing, that the reason order is deterministic, and that a transfer between same-inclusion accounts never changes state. Done when every expected status, date (Gregorian and Hijri), and reason matches.
  - Evidence (2026-10-17): host `flutter test test/zakat/hawl_test.dart` 31/31. Covers FX-02, 04, 05 (with its variant and `assertionConflict`), 06, 10, 13, 14, 15, and 16, sticky review, RES-01 reason order under shuffling, and same-inclusion transfers. Engineering interpretations of open points are listed in `validation/domain.md`. Dependency T001 (independent review) is still open; implemented ahead of it per the 2026-10-17 host-test decision.

- [x] T010 Implement the anniversary estimate and persistent assessments.
  - Files: `apps/mobile/lib/features/zakat/domain/zakat_estimate.dart`, `apps/mobile/lib/features/zakat/domain/hawl_evaluator.dart`, `apps/mobile/test/zakat/estimate_test.dart`.
  - Depends: T009. Trace: FR-011, FR-012; ACC-05; HWL-08, PRC-02–03, RCP-01, DEB-01–05.
  - Verify / done: Test these fixtures:
    - FX-03: 1000000, not rounded, with the next hawl starting 2026-01-21.
    - FX-07: exact 1750001/2 gives 875001, rounded.
    - FX-08: 1225000 with the three receipts itemised. The RCP-02 alternative is not executed; it is asserted only as documented data.
    - FX-09: current status `belowNisab`, with the 2026-01-21 assessment still outstanding at 1000000 and not subtracted from the new base.
    - FX-12: 875001 on the clamped anniversary.

    Also test that two consecutive anniversaries produce two assessments, that an investment-inclusive base gives `needsReview` with an illustrative amount, and that no debt deduction exists. Done with exact minor units and rounding flags.
  - Evidence (2026-10-17): host `flutter test test/zakat/estimate_test.dart` 13/13. Covers FX-03, 07, 08, 09, and 12, two consecutive anniversaries (2026-01-21 and 2027-01-11) without deduction, the investment-inclusive illustrative `needsReview`, and the absence of any debt or deduction kind. Exact minor units and rounding flags (`validation/domain.md`). Dependency T001 (independent review) is still open; implemented ahead of it per the 2026-10-17 host-test decision.

- [x] T011 Implement the executable fixture runner over `fixtures.json`.
  - Files: `apps/mobile/test/zakat/support/fixture_loader.dart`, `apps/mobile/test/zakat/policy_fixtures_test.dart`.
  - Depends: T010. Trace: FR-013, FR-014; ACC-06.
  - Verify / done:
    1. Load the JSON with `dart:io` and `dart:convert` (host-only, test code), and check that `policyId` is `provisional-2026.1` and `policyStatus` is `UNAPPROVED`.
    2. Build the inputs from the JSON for every fixture and variant, and assert:
       - `expected`;
       - `expectedTimeline`;
       - `negativeChecks`;
       - `thresholdDerivation`.
    3. Assert that `alternatives` entries are present but not executed under this version.
    4. An unknown key, or a missing fixture among FX-01 to FX-16, fails the test.

    Done when all 16 fixtures and their variants pass from the canonical file without copying it.
  - Evidence (2026-10-17): host `flutter test test/zakat/policy_fixtures_test.dart` 28/28 from the canonical file, which is never copied. Covers FX-01 to FX-16, 4 variants, negative checks, threshold derivation, and alternatives checked as not executed. Unknown keys and missing fixtures fail. The runner found the FX-14 defect, corrected in both fixture files (`validation/domain.md`). Dependency T001 (independent review) is still open; implemented ahead of it per the 2026-10-17 host-test decision.

## Phase 4 — Verification and handoff

- [x] T012 Prove domain purity, scope and full-suite health.
  - Files: `apps/mobile/test/zakat/policy_test.dart`, `specs/003-zakat-policy/validation/domain.md`.
  - Depends: T011. Trace: FR-015; ACC-08.
  - Verify / done:
    1. Add a host test asserting that files under `lib/features/zakat/` import only:
       - `dart:core`;
       - `core/money/*`;
       - `core/time/*`;
       - `features/ledger/domain/selections.dart`;
       - files in their own directory.

       They must import no `package:flutter`, `dart:io`, or network code, and no `DateTime.now`.
    2. Run `flutter analyze` and the full `flutter test`. 002's `release_scope_test.dart` must still pass, and `pubspec.yaml`/`pubspec.lock` must be unchanged.
    3. Record the commands, counts, and toolchain in `validation/domain.md`.

    Done when everything passes and no route, ARB key, or widget references the zakat domain.
  - Evidence (2026-10-17): purity test in `policy_test.dart`. `flutter analyze` reports no issues, and the full `flutter test` passes 824/824 (704 baseline + 120 zakat), including 002 `release_scope_test.dart`. `pubspec.yaml`/`pubspec.lock` are unchanged. No route, ARB key, or widget references the domain. Commands, counts, and the toolchain are in `validation/domain.md`. Dependency T001 (independent review) is still open; implemented ahead of it per the 2026-10-17 host-test decision.

- [ ] T013 Publish the incomplete-gate handoff for PRD step 3.
  - Files: `specs/003-zakat-policy/validation/README.md`, `specs/README.md`, `CLAUDE.md`.
  - Depends: T012. Trace: FR-001–015; ACC-01–09.
  - Verify / done: Link evidence per ACC ID. List the following as open:
    - T002 and T003;
    - D-SCOPE-01 and D-POL-01 to D-POL-10;
    - the ledger adapter and persistence (step 3);
    - the requirement that step 3 show results only as provisional until an approved version exists.

    Done when the handoff exists with ACC-09 explicitly open. **This task stays unchecked while T002 or T003 is open**, as 002 T040 does. Record an incomplete handoff instead.
  - Left unchecked (2026-10-17): T002 and T003 are open. The handoff files (`validation/README.md`, `specs/README.md`, `CLAUDE.md`) were not written in this increment. Host evidence is indexed in `validation/domain.md`.
  - Status (2026-10-18): **incomplete handoff recorded** in [validation/README.md](validation/README.md) (ACC-09 open; T001, T002, T003 open). Left unchecked. `specs/README.md` and `CLAUDE.md` were updated the same day.

## Story delivery and coverage

| Story | Tasks | Observable result |
|---|---|---|
| US1 (P1) reviewable rule set | T001, T003 (deferred), T005 | Policy covers PRD §3; the model refuses certification |
| US2 (P1) Hijri dates | T004 | Deterministic conversion and clamped anniversaries |
| US3 (P1) nisab comparison | T006, T007 | Ceiling threshold, exact comparison, unknowns explicit |
| US4 (P1) hawl states | T008, T009 | Start, interruption, and review reasons per fixture |
| US5 (P2) estimate | T010 | 1/40 half-up per assessment; outstanding obligations persist |

| Acceptance | Primary tasks | Final evidence |
|---|---|---|
| ACC-01 | T001 | T001 |
| ACC-02 | T004 | T011, T012 |
| ACC-03 | T006, T007 | T011, T012 |
| ACC-04 | T008, T009 | T011, T012 |
| ACC-05 | T010 | T011, T012 |
| ACC-06 | T011 | T012 |
| ACC-07 | T005 | T012 |
| ACC-08 | T012 | T012, T013 |
| ACC-09 | T003 (deferred) | T003 |

## Task-generation validation

Document checks only:
- IDs T001 to T013 are unique and sequential;
- dependencies are acyclic;
- FR-001 to FR-015 and ACC-01 to ACC-09 are covered;
- every task lists files, dependencies, and a procedure;
- no task is checked;
- deferred tasks are labelled and stay unchecked.

No Dart code was written and no runtime check was executed when this file was generated.
