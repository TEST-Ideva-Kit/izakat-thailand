# 003 domain validation record (host)

**Date:** 2026-10-17. **Scope:** tasks T004 to T012 of [tasks.md](../tasks.md). **Policy:** `provisional-2026.1`, **UNAPPROVED**.

> This record shows only that the code executes an unapproved engineering proposal as written, using synthetic fixtures. It is not religious approval. ACC-09 (T003) stays open. No result may be shown as a certified Zakat obligation. 002 FR-021 stays in force.

## Toolchain

| Item | Value |
|---|---|
| Flutter | 3.47.7 stable (vendored `.tooling/flutter`, revision abaf9c5237) |
| Dart | 3.13.5 stable, macos_arm64 |
| Host | macOS 27.0.1, arm64 |
| Dependencies | none added. `pubspec.yaml` and `pubspec.lock` are unchanged (`git diff --quiet` passes). |
| Device / emulator | not used. The domain is pure Dart, and device and human validation are deferred (user decision 2026-10-17). |

## Commands and results

Run from `apps/mobile/` with `.tooling/flutter/bin` on `PATH`.

| Command | Result |
|---|---|
| `flutter test` (baseline, before any 003 code) | 704 passed |
| `flutter test test/zakat` with tests only, before the domain existed | 7 of 7 suites failed to load (red) |
| `flutter test test/zakat` | 120 passed, 0 failed |
| `flutter test test/zakat/hijri_calendar_test.dart` | 14 passed (ACC-02) |
| `flutter test test/zakat/policy_test.dart` | 10 passed (ACC-07, T012 purity) |
| `flutter test test/zakat/nisab_test.dart` | 10 passed (ACC-03) |
| `flutter test test/zakat/selected_base_test.dart` | 14 passed (ACC-03) |
| `flutter test test/zakat/hawl_test.dart` | 31 passed (ACC-04) |
| `flutter test test/zakat/estimate_test.dart` | 13 passed (ACC-05) |
| `flutter test test/zakat/policy_fixtures_test.dart` | 28 passed (ACC-06) |
| `flutter test` (full host suite, including 002 `release_scope_test.dart`) | **824 passed**, 0 failed (704 + 120) |
| `flutter analyze` | No issues found |
| `dart format --output=none --set-exit-if-changed lib/features/zakat test/zakat` | 0 changed |

## What the tests cover

- **Calendar (T004):**
  - Every day from 1900-01-01 to 2199-12-31 round-trips. Consecutive days map to consecutive Hijri days.
  - `gregorianToJdn` matches the `DateTime.utc` epoch-day count (+2440588) for every day.
  - JDN 1948440 is 1 Muharram 1 AH and a Friday. The leap set of 1441–1470 is correct, and that cycle has 10,631 days.
  - All 115 Gregorian/Hijri pairs in `fixtures.json` convert both ways.
  - Every column of the 30-row date reference table in `fixtures.md` is recomputed.
  - FX-12 clamps to 29 Dhu al-Hijjah 1448 = 2027-06-05, and its negative checks are not produced.
  - Out-of-range dates give a typed failure.
- **Policy model (T005):** `provisional2026_1` is unapproved, has no record, and its parameters equal `fixtures.json` `parameters`. An approved version without a complete reviewer record throws. Every result and assessment has `isCertified == false`, the policy ID, the status, and the label keys. The status, evidence, and reason enums match RES-01 and the JSON.
- **Threshold (T006):** 34,000,000 and 35,700,000. For FX-13 the exact threshold is `25062250000000/735523` and the ceiling is 34,074,054, with the one-satang boundary. A price aged 30 days is valid and one aged 31 days is missing. Future prices are ignored. Invalid mass, purity, price, or currency is rejected.
- **Selected base (T007):** full, specified, excluded, undecided, stale, and missing history. FX-11: no rate is needed for a zero, `missingFxRate` gives a known subtotal plus the unconverted USD, and a rate of 3500/100 gives 5,250,000. Rounding is per contribution. Investment and restricted sensitivity are tested. A selection is never applied before its effective date.
- **Input and timeline (T008):** the input rejects unknown accounts, currency mismatches, events after the as-of date, and duplicate IDs. Evaluation points include anniversaries. The FX-14 replay is checked, with the valuation target replacing the balance. FX-16 gives `B_min` = 33,000,000, and its instant variant gives [36,000,000, 38,000,000, 35,000,000]. Every fixture's `expectedTimeline` and `expected` are matched under 5 shuffled input orders each.
- **State machine (T009):** FX-02, FX-04, FX-05 (with its variant and `assertionConflict`), FX-06, FX-10, FX-13, FX-14, FX-15, and FX-16 are covered. Review stays sticky after a later supported crossing, and reasons keep RES-01 order under shuffling. Same-inclusion transfers never change the state, and an included-to-excluded transfer gives `scopeChangeOnly`. Opening an account during tracking gives `startUnknown`. `missingBenchmark`, `adjustmentTiming`, and `incompleteTransfer` are covered.
- **Estimate (T010):** FX-03, FX-07 (`1750001/2` → 875,001), FX-08 (with itemised receipts), FX-09 (outstanding persists), and FX-12 are covered. Two consecutive anniversaries produce two assessments (2026-01-21 and 2027-01-11), and the second is not deducted. An investment-inclusive base gives `needsReview` with an illustrative amount of 1,025,000. No debt or deduction kind exists.
- **Fixture runner (T011):** `fixtures.json` is read from `../../specs/003-zakat-policy/policy/fixtures.json` and never copied. It checks that the policy ID is `provisional-2026.1` and the status is `UNAPPROVED`.
  - All of FX-01 to FX-16 must be present, in order.
  - Every fixture is executed with its `expected` and `expectedTimeline`. All 4 variants are executed; each prose `change` maps to an explicit input change, and an unmapped one fails.
  - Every `negativeChecks` entry is checked and each wrong method is reproduced. The `thresholdDerivation` values are checked: exact, approxMinor, ceiling, factor 5.7782, and the PRD 5.66 value 33,377,020.
  - `alternatives` are checked for being present, consistent, and **not** produced.
  - Any unknown key fails.
- **Purity (T012):**
  - Files under `lib/features/zakat/` import only `core/money/*`, `core/time/*`, `features/ledger/domain/selections.dart`, and their own directory.
  - They contain no `package:flutter`, `dart:io`, `DateTime.now`, `double`, or exports.
  - The calendar imports only `core/time/effective_date.dart`.
  - No file outside `lib/features/zakat/` (routes, ARB, or widgets) references the domain.

## Fixture defect found and corrected

| Fixture | Defect | Correction |
|---|---|---|
| FX-14, 2026-03-15 | The base was published as 34,500,000. The inputs give 29,500,000 (bank) + 4,500,000 (fund valuation target, which replaces the 3,500,000 balance; the fixture's own derived adjustment is +1,000,000) = **34,000,000**. The published `baseWithoutInvestmentsMinor` of 29,500,000 is also inconsistent with 34,500,000. | `fixtures.json` `expectedTimeline[2].baseMinor` and `expected.selectedBaseMinor` were changed to 34,000,000, and a `note` was added. The `fixtures.md` table row was corrected, with a dated correction paragraph. The inputs are unchanged. The base equals the threshold, so under NIS-06 it still meets nisab. The status `needsReview`, the reason `declaredInvestment`, the cause test (held base 33,000,000, below), and the INV-02 (a) alternative are unchanged. The arithmetic was re-derived by hand. |

The code was not changed to fit the fixture. The runner found the defect, and it was re-derived independently before both documents were corrected. T001 (independent review) should re-check this correction.

## Engineering interpretations (all OPEN; for the reviewer)

The policy text does not settle these points. The domain implements the most conservative reading. Each item cites the rule it interprets.

1. **First point (NIS-05, HWL-02):** evaluation points start at the first recorded movement. Earlier selection or benchmark dates are not "known below-nisab" points.
2. **Stale specified amount (SCO-01):** any movement of the account dated after the selection's effective date makes it stale, even if the balance later returns to the same number.
3. **Missing selection history (SCO-03):** reported as `undecidedSelection`, because RES-01 has no separate code.
4. **Assertions (HWL-09, D-POL-05; changed 2026-10-17):**
   - At most one assertion is allowed, with a non-blank source and reason.
   - It supplies the start only when the first point meets nisab, the assertion is dated on or before that point, and the asserted anniversary is **after** that point. If the anniversary is on or before the first point, the result is `anniversaryBeforeRecords` and the attested hawl is never evaluated back in time.
   - A first point that meets nisab but is dated before the assertion gives `startUnknown` and `assertionConflict`.
   - A conflict needs a known below-nisab point **on or after** the asserted date (HWL-09). A first point below nisab and dated before the assertion is not a conflict: the hawl follows the records. A record-supported start on the asserted date agrees with it (evidence `supportedByRecords`). A record-supported start on another date, or a below-nisab point on or after the asserted date before records start a hawl, gives `assertionConflict`.
   - Any later known below-nisab point while the attested hawl is running, including a confirmed intraday dip and hawls chained from it by HWL-08, gives `assertionConflict`. A chained hawl keeps evidence `userAttested`.
5. **Targets (FR-03, INV-01):** date-only valuations and reconciliations are end-of-day values, and only one is allowed per account per day. Confirmed instants are applied in time order.
6. **Worst-case minimum (CHR-01; changed 2026-10-17):** it is computed only while a hawl is running. It applies when a day has two or more movements and at least one is date-only. A movement counts as a decrease when its net effect on the selected base is negative, so a same-inclusion transfer is never a decrease. Valuation and reconciliation targets are end-of-day values and are not moved earlier, so `B_min` is the lower of the start-of-day base with every decreasing flow applied and the closing base. An unknown candidate (for example a negative balance) makes the point ambiguous with that candidate's reasons.
   - **Confirmed instants (HWL-03, HWL-04; changed 2026-10-17):** with every instant confirmed, the intraday minimum counts for continuity. A dip below nisab caused by a supported spending event interrupts the hawl; a later receipt on the same day that reaches nisab again starts a new hawl on that date, and the point's transition is `interrupted`. Any other cause of the dip, or a base already below nisab before the day's first movement, needs review with the HWL-06 reason. Before this change a confirmed dip was ignored (the closing base alone was checked), while the same movements without times gave `chronologyUnknown`.
7. **Cause test, FX hold (EVAL step 5, THR-02):** the held computation uses the previous point's rate where one exists. Otherwise it uses the current point's rate, for example for a currency whose previous contribution was zero (FX-11 variant). Conflicting same-date rates give `conflictingFxRates` (changed 2026-10-17; previously reported as `missingFxRate`).
8. **Unsupported causes (HWL-06):**
   - An opening after the first point gives `startUnknown` (HWL-02).
   - An account's first selection is not a scope change.
   - An upward reconciliation gives `unsupportedTransition`.
9. **Sensitivity (INV-02, OWN-05):** this is checked at every point that meets nisab while a hawl is running or starting. An anniversary base with a non-zero investment or restricted contribution gives a `needsReview` assessment with an illustrative amount, and the state enters sticky review.
10. **Certification:** `isCertified` is always false, including under a future approved version, until step 3 defines certified presentation.
11. **Calendar range:** an anniversary beyond 2199-12-31 is reported as unknown (null), never extrapolated.
12. **Negative balances (OWN-07, added 2026-10-17):** a full selection of a negative owned balance is unknown with `negativeBalance` and is left out of the known subtotal. It never lowers the base, so it is never an automatic debt deduction (DEB-01).
13. **Specified amounts (SCO-01, changed 2026-10-17):** the input rejects a specified amount above the owned balance at its effective date, a specified selection without an amount, and an amount on another mode (`invalidSelection`). The base assembly treats a specified amount above the owned balance as stale.

## Independent domain review (2026-10-17)

An independent engineering review of the domain code (not the T001 document review, and not religious approval) reported the findings below. Each was fixed test-first: the regression tests in `test/zakat/domain_review_test.dart` were written before the fix and failed to compile against the old API, and the behavioural assertions reproduce the reviewer's cases.

| Severity | Finding | Resolution | Test |
|---|---|---|---|
| HIGH | An asserted start whose anniversary is on or before the first record was evaluated back in time; P1b listed 2025-12-25 twice and doubled the base to 100,000,000 (`dueProvisional` 2,500,000); P1 produced a back-dated 1,250,000. | `anniversaryBeforeRecords` review; the run loop now throws `StateError` if a point is not strictly after the previous one. | `P1: FX-05 with an assertion of 2024-06-01 is never back-dated`; `P1b: an anniversary on the first record is not processed twice` |
| MEDIUM | `assertionConflict` was raised for a below-nisab first point dated before the assertion (P2). | Interpretation 4 above. P2 now equals the no-assertion result (`hawlRunning` from 2026-02-01). | `P2: a below-nisab point before the asserted date is no conflict`; `a below-nisab point on or after the asserted date conflicts`; `a record-supported start on another date conflicts` |
| MEDIUM | A confirmed intraday dip below nisab was ignored (P5). | Interpretation 6 above; fixture FX-16 variant 1. | `P5: an expense dip interrupts; the later income restarts`; `a dip caused by an unsupported event needs review`; `an attested hawl with a confirmed dip is assertionConflict`; FX-16 `variant 1` (fixture runner and 004 `planning_input_test.dart`) |
| MEDIUM | A negative full balance lowered the base (P3: 33,000,000 `belowNisab`), an automatic debt deduction. | OWN-07, `negativeBalance` (interpretation 12). | `P3: the negative account is unknown, not subtracted`; `assembleSelectedBase clamps a negative contribution and flags it` |
| MEDIUM | `Assessment` had no policy status. | `Assessment.policyStatus` from the policy. The 004 snapshot already stores the policy status, and its canonical inputs encoding contains only inputs, so no digest changed. | `every assessment has policyStatus unapproved`; `policy_test.dart` results test |
| LOW | Specified amount above owned (P4), specified without amount, amount on another mode accepted. | `invalidSelection`; stale in base assembly (interpretation 13). | `P4: ...`; `specified mode needs an amount; other modes reject one`; `assembleSelectedBase treats specified above owned as stale` |
| LOW | Blank assertion source or reason accepted. | `invalidAssertion`. | `a blank assertion source or reason is rejected` |
| LOW | `PolicyVersion.approved` accepted the ID `provisional-2026.1`. | `ArgumentError`. | `an approved version may not reuse the id provisional-2026.1` |
| LOW | A threshold beyond int64 was reported as `missingBenchmark`. | `ThresholdOverflow`; the evaluation fails with `overflow`. | `a threshold beyond int64 is an overflow, not missingBenchmark` |
| LOW | `withoutInvestments` and `sensitivityReasons` used int arithmetic. | `Money.minus` (null on overflow) and BigInt comparison. | `sensitivity and the base without investments use wide arithmetic` |
| LOW | `B_min` with a same-day target was too high (start 100, expense 30, target 80 gave 80). | Lowest candidate (interpretation 6). | `B_min is the lowest candidate with a same-day target` |
| LOW | Conflicting same-date FX rates were reported as `missingFxRate`. | `conflictingFxRates` (interpretation 7). | `conflicting same-date rates are conflictingFxRates` |
| LOW | The public `jdnToHijri` accepted days before the epoch. | `ArgumentError` before JDN 1948440. | `jdnToHijri rejects a day before the epoch` |
| LOW | The fixture runner did not check per-point reasons or assessment start, evidence, reasons, and receipts. | Checked; fixtures updated (see `fixtures.md`, "Changes after the independent domain review"). | every fixture, through `policy_fixtures_test.dart`, `hawl_test.dart`, and 004 `planning_input_test.dart` |

Deliberate test updates: the RES-01 enum list gained three codes; the calendar test now expects 128 date pairs and 31 table rows; `ThresholdLookup` switches in `nisab_test.dart` and `benchmark_records_test.dart` gained the overflow case; the FX-16 variant tests in `hawl_test.dart` and 004 `planning_input_test.dart` select variants by index. No published `expected` or `expectedTimeline` value changed.

| Command (from `apps/mobile/`) | Result |
|---|---|
| `flutter test test/zakat/domain_review_test.dart` before the fix | compile errors (new codes and APIs missing) |
| `flutter test test/zakat` | 273 passed |
| `flutter test` | **1063 passed** (1039 before the review fixes) |
| `flutter analyze` | No issues found |
| `dart format --output=none --set-exit-if-changed lib/features/zakat test/zakat` | 0 changed |

## Not covered here

- Independent policy and fixture review (T001).
- The provider decision (T002) and scholarly approval (T003).
- The incomplete-gate handoff (T013).
- The ledger adapter, persistence, UI, and payments allocation (PRD step 3).
- An independent re-review of the 2026-10-17 review fixes and of the new and changed rules (OWN-07, HWL-03, HWL-04, HWL-09, CHR-01, FXR-02).
