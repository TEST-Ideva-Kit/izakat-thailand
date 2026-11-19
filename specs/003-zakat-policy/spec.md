# Feature specification: Provisional Zakat calculation policy and domain

**Feature ID:** 003-zakat-policy
**Created:** 2026-10-17
**Status:** Draft. The policy document and fixtures are proposed. A host-tested pure-Dart domain exists, covering tasks T004 to T012 (2026-10-17; see [validation/domain.md](validation/domain.md)). The policy is **UNAPPROVED**, and ACC-01 and ACC-09 are open.
**Branch:** Work continues on `002-core-ledger`; this specification creates no feature branch.
**Source:** [PRD v1.1](../PRD.md), delivery step 2 "Policy and calculation feasibility" (§9), §3, §4E, FR-04, FR-04A, FR-05, FR-06, §8
**PRD dependency:** Written against PRD v1.1, working-tree sha256 `e169c28e36faefa685fa55f0ed4b0596a27878a0785875e940bfa12336ece82d` (uncommitted as of 2026-10-17). PRD v1.1 exists only as an uncommitted working-tree change to `specs/PRD.md`; the committed file is an earlier version. Re-check every PRD citation in this feature if the committed PRD differs from this hash.
**Governance:** [Constitution v2.0.0](../../.specify/memory/constitution.md), principle IV in particular
**Policy:** [provisional-2026.1](policy/provisional-2026.1.md). **Fixtures:** [fixtures.md](policy/fixtures.md) and [fixtures.json](policy/fixtures.json)

**User need:** Before Zakat planning (PRD step 3) can be built, the project needs four things:
- a written, versioned rule set that the owner can approve or correct by recording al-Majmūʿ citations (PRD §3);
- a deterministic Hijri calendar;
- a defined treatment of nisab prices, FX, and uncertain history;
- executable worked examples proving that the code does what the document says.

## Increment boundary

This increment delivers:

1. A versioned **provisional** policy document (`provisional-2026.1`). It covers every PRD §3 checklist item, with proposed behaviour, alternatives, references, and an OPEN review status for each rule.
2. Proposed synthetic worked fixtures, in human-readable and machine-readable form.
3. A pure-Dart domain under `apps/mobile/lib/features/zakat/domain/`, implemented by [tasks.md](tasks.md):
   - the versioned policy model
   - tabular Hijri calendar conversion and anniversaries
   - the nisab threshold from dated benchmark prices
   - selected-base assembly from supplied dated contributions
   - the hawl state evaluation
   - the 2.5% estimate
   - an executable fixture runner

The domain runs only under host tests.

This increment does **not** deliver:
- any user interface, ARB strings, or navigation;
- persistence of assessments;
- reminders, payments allocation UI, or reports;
- an adapter from 002 ledger replay into policy inputs (PRD step 3);
- public price or FX feeds;
- Supabase policy distribution;
- any claim of scholarly approval.

002 FR-021 stays in force: the shipped app shows no nisab, hawl, or due status. Every output of the domain is labelled provisional and unapproved, and cannot be represented as certified.

## User scenarios and testing

"User" here means the product owner, the future reviewer, and the engineer building PRD step 3. End users see nothing from this increment.

### Story 1 — Review an explicit, versioned rule set (P1)

As the product owner preparing for scholarly review, I can read every calculation rule with its alternatives and open status. A reviewer can then approve, change, or reject each one by ID.

**Independent test:** Walk through PRD §3 bullet by bullet and find the rule IDs that cover each item. Confirm that the header states UNAPPROVED, has no reviewer and no approval date, and forbids certified presentation.

1. Given PRD §3, when each checklist item is looked up in the policy's coverage table, then at least one rule ID addresses it, with proposed behaviour, alternatives, references, and status.
2. Given any rule, then its status is "OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3)". It cites only PRD links or named works, and marks missing passages as "reference needed".
3. Given the policy model in code, when a caller requests an approved or certified result under `provisional-2026.1`, then the request is impossible or rejected. Every result carries the policy ID and the `UNAPPROVED` status.

### Story 2 — Convert dates to Hijri and compute anniversaries deterministically (P1)

As the step-3 engineer, I can convert a confirmed Gregorian civil date to a Hijri date and compute a hawl anniversary without network data, packages, or a Gregorian-year shortcut.

**Independent test:** Run the calendar tests against every date pair in `fixtures.json` and a full round-trip range.

1. Given 2026-06-16, then the Hijri date is 30 Dhu al-Hijjah 1447 (1447 is a leap year), and the anniversary is 29 Dhu al-Hijjah 1448, which is 2027-06-05.
2. Given an event at 23:30 Asia/Bangkok on 2026-06-16, then its Hijri date is taken from its captured civil date. A later device time-zone change does not alter it.
3. Given any day from 1900-01-01 to 2199-12-31, then Gregorian → Hijri → Gregorian is the identity, and consecutive days map to consecutive Hijri days. Dates outside the declared range are rejected, not extrapolated.

### Story 3 — Compare a selected base with a dated nisab (P1)

As the step-3 engineer, I can derive the threshold from a dated benchmark price record and compare it exactly with a selected base built from explicit contributions.

**Independent test:** Run the FX-01, FX-02, FX-11, and FX-13 fixtures.

1. Given 4,000.00 THB per gram of fine gold, then the threshold is 34,000,000 minor units. A base of 34,000,000 meets nisab, and a base of 33,999,999 does not.
2. Given a Thai 96.5% bar quote of 58,970.00 per 15.244 g, then the threshold is the ceiling of the exact rational, 34,074,054. A base of 34,074,053 is below.
3. Given no benchmark within 30 days, or a missing same-date FX rate for a non-zero foreign contribution, or an undecided or stale selection, then the base or threshold is unknown. The result is `needsReview` with a specific reason, and zero is never used.

### Story 4 — Follow a hawl through starts, interruptions and uncertainty (P1)

As the step-3 engineer, I can evaluate a dated history and get the hawl state, its dates, and the reasons for any review.

**Independent test:** Run FX-03 to FX-06, FX-09, FX-10, and FX-14 to FX-16.

1. Given a known below-nisab point followed by a receipt that meets nisab, then a hawl starts on that date (`supportedByRecords`).
2. Given the first record already meets nisab, then the result is `needsReview` (`startUnknown`). The start is never the opening date.
3. Given an expense that drops the base below nisab, then the hawl is interrupted on that date, and a later crossing starts a new hawl. Given an expense that leaves the base at or above nisab, then the hawl continues.
4. Given a drop or crossing caused only by a price change, a selection change, a declared investment valuation, or unknown same-day order, then the result is `needsReview` with the matching reason. The hawl is neither interrupted nor confirmed.

### Story 5 — Produce a provisional anniversary estimate that later events cannot erase (P2)

As the step-3 engineer, I can compute `base × 1/40` at a completed anniversary, rounded once half-up, and keep the assessment outstanding through later spending.

**Independent test:** Run FX-03, FX-07, FX-08, FX-09, and FX-12.

1. Given base 35,000,020 at the anniversary, then the amount is 875,001, with rounding flagged.
2. Given receipts during the hawl, then the proposed rule (RCP-01) assesses the whole closing base and itemises the receipts. The fixture also records the RCP-02 alternative for the reviewer.
3. Given an assessment of 1,000,000 followed by spending below nisab, then the current status is `belowNisab` and the assessment remains outstanding at 1,000,000.

## Functional requirements

| ID | Requirement | PRD trace |
|---|---|---|
| FR-001 | Publish policy `provisional-2026.1` with a header (ID, UNAPPROVED, reviewer none, approval date none, no-certification statement) and rule entries (ID, proposed behaviour, alternatives, references, OPEN status) covering every PRD §3 item. | §3 |
| FR-002 | Model policy versions in code. An approved version requires a reviewer name, approval date, references, and approved fixture IDs. `provisional-2026.1` has none and cannot produce certified results. Retain historical versions. | §3 release policy, constitution IV |
| FR-003 | Implement the tabular Hijri calendar of CAL-01 (civil epoch JDN 1948440, 30-year leap cycle) using integer arithmetic and SDK types only. Declare and enforce a supported range. | FR-05 |
| FR-004 | Map each event's captured Gregorian civil date (with its captured time zone) to Hijri. Never re-date stored events on a time-zone change. Ignore sunset under this version. | FR-05 |
| FR-005 | Compute anniversaries as the same Hijri month and day in the next year, clamping a missing day 30 to the month's last day. Never add a Gregorian year or a fixed day count. | FR-05, HWL-07 |
| FR-006 | Represent dated benchmark price records (price minor units, unit mass mg, purity ratio, date, source, user-supplied flag). Derive the ceiling threshold from the 85 g fine-gold nisab exactly. Apply the 30-day validity window. | FR-06, NIS-01–06 |
| FR-007 | Assemble the selected base per evaluation point from supplied dated contributions: full, specified (fresh or stale), excluded, or undecided. Convert foreign currency only with a same-date rate, rounding half-up per contribution. Unknown contributions yield an unknown base and a labelled known subtotal. | FR-01, FR-06, SCO-01, FXR-01–02 |
| FR-008 | Evaluate the hawl with the deterministic EVAL procedure. This covers evaluation points, the worst-case same-day minimum, the cause test, the start/interruption/review state machine, sticky review, and anniversaries feeding the next hawl. | FR-04, HWL-01–09, CHR-01 |
| FR-009 | Classify unsupported transitions with the reason codes of RES-01. Never interrupt, start, or certify on a scope-only, price-only, FX-only, investment-only, adjustment-timing, untracked-transfer, or chronology-ambiguous change. | §3, FR-04, HWL-06 |
| FR-010 | Treat outcomes that depend on declared investments as `needsReview` planning estimates (INV-02). Do not add investment features beyond 002. | §3 bullet 3, D-SCOPE-01 |
| FR-011 | At a completed anniversary, compute `roundHalfUp(B(A) × 1/40)` once per assessment. Return the exact rational and a rounding flag. Apply no debt or earmark deduction. | FR-04A, PRC-02–03, DEB-01–02 |
| FR-012 | Keep produced assessments in the result with their outstanding amount. Later events in the same evaluation never remove them. | §3, FR-04, DEB-04 |
| FR-013 | Return, for an as-of date: status, evidence quality, reasons, selected base or known subtotal, threshold, start/anniversary/interruption dates in Gregorian and Hijri, amount, assessments, the policy ID, the policy status, and the required label text keys. | FR-04, FR-04A, RES-01–03 |
| FR-014 | Execute every fixture in `specs/003-zakat-policy/policy/fixtures.json` as a host test, including variants and negative checks. A mismatch fails the test. The JSON file stays the single source. | §8, §9 |
| FR-015 | Keep the domain pure Dart, with no Flutter, I/O, network, clock, or new package imports in `lib/features/zakat/`. Wire no route, ARB string, or widget, so 002's release-scope test still passes. | constitution II, 002 FR-021 |

## Edge cases and required outcomes

- A benchmark older than 30 days at an evaluation point gives `missingBenchmark`. A price is never extrapolated.
- A confirmed zero foreign balance needs no rate. An unknown balance is not zero.
- A specified amount that became stale after a balance change gives `staleSelection`, even if the balance later returns to the same number.
- A selection effective date after an evaluation point does not apply to that point (SCO-03).
- Several anniversaries before the as-of date are each evaluated in order and produce separate assessments.
- An anniversary falling on a day with date-only movements uses that day's closing base, plus the worst-case check for continuity.
- An asserted start contradicted by a recorded below-nisab point gives `assertionConflict`. Both remain visible.
- Input with mixed currencies and no reporting conversion is never summed directly.
- An out-of-range date is rejected with a typed error. It is not wrapped or clamped.
- int64 overflow in any persisted-size value is rejected, matching 002 money rules.

## Key entities

- **Policy version:** ID, status (unapproved or approved), reviewer, approval date, references, rule parameter set (benchmark metal, nisab mass and purity, validity windows, rate, rounding modes), and approved fixture IDs.
- **Hijri date / calendar convention:** year, month, day, and convention ID `tabular-civil-2026.1`.
- **Benchmark price record:** date, price, unit mass, purity, source, and user-supplied flag.
- **Policy input:** as-of date, accounts (type, currency, flags), dated movement facts with kind and time precision, dated selections, benchmark records, FX records, start assertions, and saved assessments/payments. In this increment the input is constructed by tests and fixtures, not from the ledger.
- **Evaluation point:** date, closing base or unknown, worst-case minimum, threshold, classification, and transition.
- **Policy result:** status, evidence, reasons, dates, amounts, assessments, explanation items, and policy ID/status.

These are domain concepts, not a schema. Persistence is PRD step 3.

## Success criteria and acceptance evidence

| ID | Criterion | Evidence |
|---|---|---|
| ACC-01 | The policy coverage table maps every PRD §3 item to rule IDs. Every rule has the four required fields and OPEN status. The header states UNAPPROVED, reviewer none, approval none, and the no-certification statement. | Document review recorded in `validation/policy-review.md` |
| ACC-02 | Hijri conversion round-trips 1900-01-01 to 2199-12-31 and matches all fixture date pairs. FX-12 gives the clamped anniversary and fails the negative checks. | `flutter test test/zakat/hijri_calendar_test.dart` |
| ACC-03 | Threshold, comparison, FX, and selection fixtures pass: FX-01, FX-02, FX-11, FX-13, plus validity-window and stale/undecided cases. | `flutter test test/zakat/nisab_test.dart test/zakat/selected_base_test.dart` |
| ACC-04 | Hawl fixtures FX-03 to FX-10 and FX-14 to FX-16 pass with exact statuses, dates, reasons, and timelines. | `flutter test test/zakat/hawl_test.dart` |
| ACC-05 | Estimate fixtures pass with exact minor units and rounding flags. Assessments persist across later spending. | `flutter test test/zakat/estimate_test.dart` |
| ACC-06 | The fixture runner executes every entry in `fixtures.json`, including variants, alternatives marked non-executed, and negative checks. | `flutter test test/zakat/policy_fixtures_test.dart` |
| ACC-07 | No result can be certified. The policy ID, UNAPPROVED status, and label keys are present on every result. | `flutter test test/zakat/policy_test.dart` |
| ACC-08 | The domain is pure. 002's release-scope test, the whole host suite, and `flutter analyze` pass, with no new dependencies. | `flutter analyze`; `flutter test` |
| ACC-09 | The owner records an al-Majmūʿ citation for every rule and approves a policy version and its fixtures (PRD §3). | **Deferred human gate.** Stays open in this increment. |

Passing ACC-01 to ACC-08 shows that the code matches an unapproved proposal. It does not show the proposal is religiously correct. ACC-09 is required before PRD step 3 may present any non-provisional result (PRD §8 release requirement 1).

## Open decisions

| ID | Decision | Current proposal | Owner / gate |
|---|---|---|---|
| D-SCOPE-01 | **Scope conflict.** `/AGENTS.md` (workspace root) says the product scope is personal money only: cash, personal bank balances, and spendable fiat e-wallets. PRD v1.1 §2 and constitution I include user-declared investments. | The policy handles investments only as planning estimates or `needsReview` (INV-01–03). This increment adds no investment features beyond what 002 already records. | Product owner must reconcile AGENTS.md with the PRD. Neither document is modified here. |
| D-POL-01 | Gold versus silver benchmark | Gold 85 g fine; silver 595 g modelled but unused | Shafi'i reviewer |
| D-POL-02 | Benchmark price provider and licensing | User-entered dated prices only | Product owner and reviewer (PRD §9 valuation providers) |
| D-POL-03 | Valuation frequency and validity window | Sampled evaluation points; 30-day benchmark window; same-date FX | Reviewer |
| D-POL-04 | Declared investments in status and amount | `needsReview` when outcome-sensitive or included in the amount | Reviewer and product owner |
| D-POL-05 | Whether a user-attested start can yield `dueProvisional` | Allowed, with evidence `userAttested` | Reviewer |
| D-POL-06 | New receipts: single hawl (RCP-01) versus per-receipt hawl (RCP-02) | RCP-01, with itemisation | Reviewer (PRD §3 explicitly requires reconciliation) |
| D-POL-07 | Price-only crossings | `needsReview` | Reviewer (PRD §9 table) |
| D-POL-08 | Hijri convention: tabular versus Umm al-Qura versus Thai announcements; day boundary | Tabular civil epoch, civil-date boundary | Reviewer (PRD §9 calendar convention) |
| D-POL-09 | Debts, advance payments, prior unpaid zakat | No automatic deduction or crediting | Reviewer |
| D-POL-10 | Hawl completion at the close versus the start of the anniversary day | Close of day | Reviewer |

Every rule in the policy is open, not only those listed. The listed decisions are the ones most likely to change fixture outcomes.

## Scope exclusions

The following are excluded:
- UI, localization strings, notifications, and reports;
- persistence and migrations;
- the ledger-to-policy adapter;
- payments allocation;
- multiple jurisprudence profiles;
- business assets, gold/silver holdings, crypto, receivables, and any asset type outside PRD §2;
- network feeds;
- scholar recruitment and review execution, which is a human gate.
