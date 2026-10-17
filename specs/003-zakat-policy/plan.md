# Implementation plan: Provisional Zakat calculation policy and domain

**Date:** 2026-10-17 | **Feature:** 003-zakat-policy | **Branch:** `002-core-ledger` (no new branch created)

**Input:** [specification](spec.md), [policy provisional-2026.1](policy/provisional-2026.1.md), [fixtures](policy/fixtures.md) ([JSON](policy/fixtures.json)), [PRD](../PRD.md), [constitution](../../.specify/memory/constitution.md), [002 data model](../002-core-ledger/data-model.md).
**Status:** Planning document. The domain in this plan was implemented on 2026-10-17 and has host tests only ([validation/domain.md](validation/domain.md)). The policy is UNAPPROVED. No scholar review, device acceptance, or production readiness is claimed.

## Summary

Turn PRD delivery step 2 into two things:
1. a reviewable, versioned provisional policy;
2. a pure-Dart domain that executes it exactly, proven by fixtures shared with the document.

The domain takes explicit dated inputs. These are contributions, movements, selections, benchmark prices, and FX rates. It returns a provisional status, dates in Gregorian and Hijri, reasons, and amounts. It is not wired into the app. PRD step 3 will add the ledger adapter, persistence, and UI after a reviewer approves a policy version.

## Technical context

| Concern | Decision |
|---|---|
| Language / SDK | Dart in the existing `apps/mobile` Flutter project; the pinned toolchain is recorded in [002 toolchain](../002-core-ledger/validation/toolchain.md). |
| Dependencies | None added. `dart:core` only in `lib/features/zakat/domain/`. Reuse `core/money` (`Money`, `Currency`, `Ratio`, `roundHalfUp`, `MoneyResult`) and `core/time` (`CalendarDate`, `EffectiveDate`, `TimePrecision`). |
| Calendar | Tabular Islamic calendar implemented locally (CAL-01). Gregorian↔JDN uses integer arithmetic. `DateTime.utc` is permitted only as a test cross-check. |
| Arithmetic | Integer minor units, `BigInt`/`Ratio` intermediates, ceiling threshold, half-up FX per contribution, half-up zakat per assessment (PRC-01–03). No `double`. |
| Storage | None. Results are values. Assessments live in the returned result only. |
| UI | None. No routes, widgets, or ARB keys. Label text is referenced by stable keys for step 3. |
| Tests | Host unit tests under `apps/mobile/test/zakat/`. The fixture runner reads `../../specs/003-zakat-policy/policy/fixtures.json` relative to `apps/mobile/`, the same host-only repository-read pattern as `test/release_scope_test.dart`. |
| Device evidence | Not required: the feature is pure Dart and has no platform surface. User decision 2026-10-17 also defers device/human validation for the prototype. |
| Scale | Typical inputs have tens of accounts, a few thousand events, and up to about 400 evaluation points per year. Evaluation must be linear in points × accounts. No performance gate in this increment. |

## Constitution check

| Principle | Design evidence | Remaining acceptance |
|---|---|---|
| I. Personal bookkeeping first | Policy consumes only supported account types. Investments stay planning estimates (D-SCOPE-01). Bookkeeping is untouched. | Product decision on the AGENTS.md/PRD scope conflict. |
| II. Records on device | Pure Dart with no I/O or network. No public-data feed. | None in this increment. |
| III. Explicit, reproducible history | Exact rationals, explicit unknowns, no zero fallback, no synthesized prices. Each result carries the policy ID and convention ID. | Ledger adapter in step 3 must preserve this. |
| IV. Reviewed policy governs conclusions | The policy is UNAPPROVED. The type model prevents certified output. Prototype results are provisional and synthetic only. Unsupported transitions give `needsReview`. Toggles and transfers never reset the hawl. Assessments persist. | **Qualified Shafi'i reviewer approval (T003) is deferred and blocks any non-provisional result.** |
| V. Honest interactions | No UI. Labels are defined as keys with the PRD wording. | Step 3 UI and localization review. |
| Delivery boundaries | Calendar conversion and policy execution are separate files and interfaces (PRD §6). No dependency is added. | — |

No constitution violation is proposed. 002 FR-021 (no nisab/hawl/due status shown) remains in force because nothing is wired into presentation.

## Project structure

Planned files. They are not created by this planning step.

```text
apps/mobile/
  lib/features/zakat/domain/
    hijri_calendar.dart        # CAL-01..05: JDN, tabular conversion, anniversary, supported range
    policy_version.dart        # versions, approval record, parameters, provisional-2026.1 constant
    benchmark.dart             # NIS-01..06: benchmark records, validity window, ceiling threshold
    selected_base.dart         # SCO-01..03, OWN-*, FXR-01..02: contributions per evaluation point
    policy_input.dart          # dated movement facts, selections, assertions, assessments, accounts
    hawl_evaluator.dart        # EVAL: points, worst-case minimum, cause test, state machine
    zakat_estimate.dart        # PRC-02..03, DEB-01..05: 1/40 half-up, assessments, outstanding
    policy_result.dart         # status, evidence, reasons, dates, explanation items, label keys
  test/zakat/
    hijri_calendar_test.dart
    policy_test.dart
    nisab_test.dart
    selected_base_test.dart
    hawl_test.dart
    estimate_test.dart
    policy_fixtures_test.dart
    support/fixture_loader.dart
specs/003-zakat-policy/
  spec.md  plan.md  tasks.md
  policy/provisional-2026.1.md  policy/fixtures.md  policy/fixtures.json
  validation/                   # created by tasks: policy-review.md, domain.md
```

## Design

### Calendar (`hijri_calendar.dart`)

`HijriDate(year, month, day)` is validated against month lengths. The file exposes:
- `int gregorianToJdn(CalendarDate)` (Fliegel–Van Flandern);
- `CalendarDate jdnToGregorian(int)`;
- `int hijriToJdn(HijriDate)`;
- `HijriDate jdnToHijri(int)`;
- `bool isLeapYear(int)` and `int monthLength(int, int)`;
- `HijriDate anniversaryOf(HijriDate)`.

The supported range is Gregorian 1900-01-01 to 2199-12-31. Conversions outside it return a typed failure; nothing throws on user data. The convention ID is `tabular-civil-2026.1`. The calendar has no dependency on policy, money, or ledger types beyond `CalendarDate`, so it can be replaced by an approved convention (D-POL-08) without touching evaluation.

### Policy version (`policy_version.dart`)

`PolicyVersion` holds:
- `id` and `status` (`unapproved` | `approved`);
- an `ApprovalRecord?` (reviewer name, qualification, approval date, references, approved fixture IDs);
- the `PolicyParameters`: metal, nisab mass mg, nisab purity, benchmark validity days, FX validity days, rate `Ratio(1, 40)`, rounding modes, and receipt rule `singleHawl`.

An `approved` status requires a non-null, complete `ApprovalRecord` (constructor validation). `provisional2026_1` is a const with status `unapproved` and no record. Results expose `isCertified => false` whenever the version is unapproved. No API returns a certified result for an unapproved version. Historical versions are kept as separate constants and are never mutated.

### Benchmark and threshold (`benchmark.dart`)

`BenchmarkPrice` has: date, `Money` price (THB), unit mass mg (positive int), purity `Ratio` in (0, 1], source, and user-supplied flag. `thresholdOn(date, prices, params)`:
1. Select the latest price on or before the date that is within the window.
2. Compute `T_exact = nisabMassMg × priceMinor × purity.den / (unitMassMg × purity.num)` as a `Ratio`.
3. Return `ceil` in minor units together with the exact ratio and the price used.

A missing price returns a typed unknown with `missingBenchmark`. Ceiling uses `BigInt` division with the remainder adjusted toward +∞; prices are positive.

### Selected base (`selected_base.dart`)

The input per account at an evaluation point has these parts:
- closing owned balance (`Money` or unknown);
- selection mode on that date (`SelectionMode` from 002: full, specified with freshness, excluded, undecided, or none);
- account type and flags.

Contributions follow SCO-01. Foreign contributions need an FX record dated exactly on the point (`fxValidityDays = 0`). Conversion uses `Money.multiplyByRatio` / `roundHalfUp`, once per contribution. The output is either a complete base (with per-account contributions and rounding provenance) or an incomplete subtotal (known THB amount, unconverted currency amounts, reasons). "Investment-sensitive" is computed by repeating the sum with investment contributions set to zero (INV-02).

### Policy input (`policy_input.dart`)

Movement facts are dated (`EffectiveDate` from `core/time`) with these kinds:
- `opening`, `income`, `refund`, `expense`, `payment`, `transfer`;
- `valuation` (target and derived delta);
- `reconciliation` (direction);
- `ownershipChange` (actual) and `correction` marker;
- `untrackedTransfer`.

Selections are dated revisions. Assertions carry a source and reason. The input is constructed directly by tests and the fixture loader. The adapter from 002 replay is step 3 and is out of scope. Input validation rejects:
- unknown accounts;
- currency mismatches;
- events after the as-of date;
- duplicated IDs.

### Hawl evaluator (`hawl_evaluator.dart`)

This file implements the policy's EVAL procedure literally. Its parts:
- **Points:** derive the ordered evaluation points, inserting anniversaries as they become known.
- **Daily balances:** for each point, replay the day's movements to get the closing balances. Group date-only movements to compute `B_min` (all decreases first). Order instant movements by UTC instant.
- **Cause test:** recompute the point with the previous point's selection, investment values, price, and FX held, applying only supported events.
- **State machine:** `unknownPrior` → `below`/`running`/`review` with sticky review.
- **Output:** the per-point timeline (it matches `expectedTimeline` in the fixtures) and the final result.

The evaluator is pure and deterministic. The same input always yields an identical result, including order of reasons, which is the RES-01 enum order.

### Estimate and assessments (`zakat_estimate.dart`)

At a completed anniversary with continuity:
1. `exact = B(A) × 1/40`.
2. `zakatMinor = roundHalfUp(exact)`, with the `wasRounded` flag.
3. If the base includes a non-zero investment contribution, return `needsReview` with an illustrative amount instead.

The assessment captures:
- policy ID and convention ID;
- start date and anniversary;
- contributions, threshold, and benchmark used;
- amount and rounding;
- receipts during the hawl (RCP-01 itemisation);
- `outstandingMinor` (equal to the amount; no payment allocation in this increment).

Later evaluation never deletes or edits a created assessment within a run. Snapshot persistence is step 3.

### Result (`policy_result.dart`)

The result contains:
- `status` (`belowNisab`, `hawlRunning`, `dueProvisional`, `needsReview`);
- `evidence`;
- `reasons` (RES-01);
- `selectedBase` or `knownSubtotal`;
- `threshold`;
- `hawlStart`, `anniversary`, and `interruptedOn` (each `CalendarDate` + `HijriDate`);
- `zakat` (amount and exact ratio);
- `assessments`;
- `timeline`;
- `policyId` and `policyStatus`;
- `isCertified` (always false here);
- label keys `selectedScopeLabel`, `provisionalLabel`, `unapprovedPolicyLabel`.

The key names deliberately avoid the forbidden wording checked by `release_scope_test.dart`. That test scans ARB values and routes only; no ARB entries are added.

## Delivery phases

### Phase 1 — Policy documents and human gates

- **What:** Publish the policy, fixtures, and this plan. Record an independent document review. Request scholarly review and a provider decision.
- **Verification:** Coverage table, header fields, fixture cross-check (all date pairs, thresholds, and amounts recomputed independently), Markdown links, and `git diff --check`.
- **Avoid:** Calling any rule settled, inventing citations, or editing PRD/constitution/AGENTS.md.

### Phase 2 — Calendar and policy model

- **What:** Implement the Hijri calendar and the versioned policy model first. Every other part depends on them.
- **Verification:** Round-trip and continuity over the full range, leap pattern, FX-12 clamping and negative checks, fixture date pairs, and the certification guard.
- **Avoid:** `DateTime` local time, `double`, a Gregorian-year anniversary, or a package dependency.

### Phase 3 — Threshold, base, hawl, estimate

- **What:** Implement benchmark, selected base, input, evaluator, and estimate in that order, with focused tests first.
- **Verification:** Per-module fixtures, then the full runner over `fixtures.json`.
- **Avoid:** Zero for unknowns, carrying a price or rate forward beyond its window, inferring cause from event ID order, or deleting assessments.

### Phase 4 — Validation record

- **What:** Run `flutter analyze` and the full host suite. Confirm 002's release-scope test still passes. Record results in `specs/003-zakat-policy/validation/domain.md`.
- **Avoid:** Claiming scholarly approval or user-facing readiness.

## Requirement-to-verification map

| Requirements | Coverage |
|---|---|
| FR-001 | T001 document review (ACC-01) |
| FR-002 | T005 policy model tests (ACC-07) |
| FR-003–005 | T004 calendar tests (ACC-02) |
| FR-006 | T006 benchmark tests (ACC-03) |
| FR-007 | T007 selected-base tests (ACC-03) |
| FR-008–010 | T008–T009 evaluator tests (ACC-04) |
| FR-011–012 | T010 estimate tests (ACC-05) |
| FR-013–014 | T011 fixture runner (ACC-06) |
| FR-015 | T012 purity/scope checks and full suite (ACC-08) |
| ACC-09 | T003 deferred scholarly approval |

## Open gates

- **Scholarly approval (T003):** deferred human gate. Without it, every result stays provisional, and step 3 must not show a due status as certified.
- **Price/FX provider (T002):** deferred product and licensing decision. User-entered prices are the only source.
- **Scope reconciliation (D-SCOPE-01):** product owner. Until resolved, investments stay planning-estimate only.
- **Calendar convention (D-POL-08):** reviewer. The calendar module is isolated so a replacement does not affect evaluation.

No market demand, scholar approval, or release readiness is established by this plan.
