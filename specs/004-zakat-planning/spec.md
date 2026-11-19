# Feature specification: Zakat planning (provisional)

**Feature ID:** 004-zakat-planning
**Created:** 2026-10-17
**Status:** Draft for technical planning. Not implemented. Every result this feature produces runs under the **UNAPPROVED** policy `provisional-2026.1` and is labelled provisional.
**Branch:** Work continues on `002-core-ledger`; this specification creates no feature branch.
**Source:** [PRD v1.1](../PRD.md) §9 delivery step 3 "Zakat planning", §3, §4 journeys B and E, FR-01, FR-04, FR-04A, FR-05, FR-06, FR-08, FR-09, §8
**Governance:** [Constitution v2.0.0](../../.specify/memory/constitution.md), principles III, IV and V in particular
**Depends on:**
- [002 — Personal money ledger](../002-core-ledger/spec.md): built; device gate open. Supplies replay, owned balances, dated full/specified/excluded/undecided selections, FX evidence, `LedgerService`/`LedgerRepository` single-transaction writes with command receipts, and the Drift schema v1 with its migration framework.
- [003 — Provisional Zakat calculation policy and domain](../003-zakat-policy/spec.md): policy `provisional-2026.1`, the tabular Hijri calendar (`tabular-civil-2026.1`), the 85 g fine-gold nisab, and the evaluator with statuses `belowNisab`, `hawlRunning`, `dueProvisional` and `needsReview`. Its code under `apps/mobile/lib/features/zakat/domain/` is being implemented in parallel. This feature consumes only the API in [003 plan.md](../003-zakat-policy/plan.md).
- Consumed by [005 — Capture and recovery](../005-capture-recovery/spec.md) through the `PaymentHistorySource` and `AssessmentReportSource` ports defined in [contracts/planning.md](contracts/planning.md) (005 open decision D-10).

**User need:** Use my recorded money history to see where my selected amount stands against a dated nisab, follow a Hijri hawl timeline, fix an unknown or wrong start date, review the anniversary, keep a saved estimate that later spending cannot erase, and record what I paid. I must always see that these are provisional planning results under a policy no scholar has approved.

## Increment boundary

This increment delivers PRD step 3 as a **synthetic-data prototype**, on top of the 002 ledger and the 003 domain:

1. **Domain:** a ledger-to-policy adapter. It builds a dated assessable-wealth input from confirmed 002 replay, dated inclusion choices, user-entered dated gold benchmark prices and 002 FX evidence. It feeds the 003 evaluator and returns a timeline (hawl starts, interruptions, anniversaries in Gregorian and Hijri) with needs-review reasons.
2. **Data:** one additive Drift schema migration. It adds benchmark price records, start-date assertions and corrections, immutable saved estimate snapshots (with policy ID and inputs digest), payment records and their allocations to snapshots. Migration tests start from the current 002 schema version.
3. **Application:** a planning service that mirrors the `LedgerService` patterns: stable command IDs, receipts, expected revisions and atomic writes.
4. **Presentation:** Thai/English screens for the timeline, benchmark price entry, start date, anniversary review, saved estimates and payments. Every result is visibly labelled provisional and unapproved, and never says "you owe".
5. **Release scope:** a deliberate, reviewed update of 002's `test/release_scope_test.dart`. Nisab and hawl wording becomes allowed only inside the Zakat planning feature and only next to the provisional labels.

This increment does **not** deliver:
- any certified, approved or non-provisional result (needs 003 T003 scholarly approval);
- public price or FX feeds, Supabase distribution, or a licensed provider (003 T002);
- anniversary reminders or notifications (PRD FR-08; see D-08);
- PDF/CSV reports, backup or restore of the new tables (005 consumes them);
- payment receipt attachments until 005's `attachments` table exists (see the plan);
- new investment features, units, lots, prices or eligibility screening (D-01);
- multiple jurisprudence profiles, business assets, or any asset type outside PRD §2;
- a nisab or hawl summary on the 002 ledger overview (D-12).

PRD step 3 says "against approved fixtures". No approved fixtures exist. This increment is built and tested against the **proposed** 003 fixtures. That is a recorded deviation: results stay provisional until an approved policy version and fixtures exist.

Bookkeeping is never blocked. If the planning feature is unavailable, inputs are missing or the policy domain fails, the 002 ledger keeps working unchanged.

## User scenarios and testing

All examples use THB minor units (satang) where amounts are written as integers, and the 003 fixtures as the single source for expected policy outcomes.

### Story 1 — See my selected amount against a dated nisab (P1)

As a saver, I enter a dated gold price and see whether the amount I selected meets the nisab on each relevant date, with what was included, excluded, undecided or stale.

**Independent test:** Seed the ledger with the FX-01, FX-02, FX-11 and FX-13 inputs through `LedgerService`, enter the fixture benchmark prices through the planning service, and compare each evaluation point with `fixtures.json`.

1. Given a price of 4,000.00 THB per gram of fine gold dated 2026-03-01, when I save it with a source, then the threshold on that date is 340,000.00 THB. A selected base of 340,000.00 meets it; 339,999.99 does not.
2. Given a Thai 96.5% bar quote of 58,970.00 per baht-weight, then the threshold is 340,740.54 THB (the 003 ceiling), not the PRD's illustrative 5.66 × price.
3. Given no price within 30 days of a date, or an undecided or stale selection, or a foreign balance without a same-date rate, then that point shows **Needs review** with the specific reason, the known subtotal and the missing item. Zero is never used.
4. Given any comparison, then the screen shows "Based on the assets and amounts you selected.", the policy ID `provisional-2026.1`, "Unapproved policy" and "Provisional", and lists excluded, undecided and stale accounts.
5. Given I entered a price by mistake, when I replace or retire it with a reason, then the old record stays in history and affected points are recomputed.

### Story 2 — Follow my hawl timeline in Hijri and Gregorian dates (P1)

As a user, I see when a hawl started, whether it was interrupted, and when the next anniversary falls, in both calendars, with the evidence quality and any review reasons.

**Independent test:** Seed FX-03, FX-04, FX-06, FX-10, FX-12, FX-14, FX-15 and FX-16 through the ledger and compare the timeline with `fixtures.json`.

1. Given a recorded below-nisab point and a later receipt that meets nisab, then the timeline shows a start on that date in Gregorian and Hijri (`tabular-civil-2026.1`), evidence "Supported by records", and a projected anniversary labelled provisional.
2. Given an expense that takes the selected base below nisab (FX-06), then the timeline shows the interruption on 2025-06-15 and a new start on 2025-08-01. The abandoned anniversary is not shown as reached.
3. Given a crossing caused only by a price change, an inclusion change, an investment valuation or unknown same-day order (FX-10, FX-15, FX-14, FX-16), then the timeline shows **Needs review** with the matching reason and does not start or interrupt the hawl.
4. Given I correct or backdate a ledger entry, then the timeline is recomputed for the new ledger revision. While it recomputes, the previous timeline stays visible and marked as updating; it is never mixed with the new one.
5. Given an anniversary date has passed and no estimate was saved for it, then the timeline shows "Anniversary reached—review values".

### Story 3 — Reconstruct or correct my start date (P1)

As a user who does not know when my selected amount first reached nisab, I can give a known date, a date range or an estimate, with its source and reason, and keep every earlier version.

**Independent test:** Seed FX-05 and its variants, then assert, revise and withdraw start dates through the planning service.

1. Given the first record already meets nisab (FX-05), then the status is **Needs review** with "Start unknown". The start is never the registration date, first import or opening date. The screen explains what information would help.
2. Given I assert 2025-11-20 (29 Jumada al-Awwal 1447) as a known date from my own recollection, with a reason, then the start shows evidence "User-attested", never "Supported by records", and the anniversary 2026-11-10 is shown as provisional.
3. Given recorded history shows a below-nisab point after my asserted date, then the status is **Needs review** with "Your start date conflicts with your records", and both my assertion and the conflicting record are visible.
4. Given I enter the start as a Hijri date, then it is stored with its Gregorian equivalent and the convention ID.
5. Given I only know a range, then the range is stored, the status stays "Start unknown", and a projected anniversary window is shown as provisional (D-05).
6. Given I correct or withdraw an assertion, then the earlier version stays in history with its reason, and an interruption found in the records is never removed by the change.

### Story 4 — Review the anniversary and save an estimate that later spending cannot erase (P1)

As a user at my anniversary, I confirm the values on that date, see the arithmetic, and save a dated estimate that stays as it was saved.

**Independent test:** Seed FX-03, FX-07, FX-09 and FX-14, open the anniversary review, save snapshots, then post later ledger entries and corrections.

1. Given a reached anniversary, then the review lists every account with its recorded owned balance **on the anniversary date** (not today's), its selection, its contribution, the currency conversion, the last valuation date and any unresolved item.
2. Given a confirmed base of 400,000.00 THB on the anniversary (FX-03), then the screen shows "400,000.00 × 1/40 = 10,000.00 THB", labelled "Provisional estimate", with the policy ID and the unapproved status. It never says the user owes this amount.
3. Given an investment value not observed on the anniversary date, then the review asks me to record a value for that date (in the ledger) or to confirm the recorded value. A base including a non-zero investment contribution is shown as an illustrative amount that needs review (INV-02).
4. Given I save the estimate, then a snapshot is stored with the policy ID, convention ID, every input, the inputs digest, the ledger and planning revisions, the formula, the rounding flag, the status and the reasons. It cannot be edited.
5. Given that saved estimate (FX-09), when I later record a 300,000.00 THB expense on 2026-02-10 that takes the base below nisab, then the current timeline shows "Below nisab" with the interruption on 2026-02-10, and the saved 2026-01-21 estimate still shows 10,000.00 THB.
6. Given I later correct an entry from before the anniversary, then the saved estimate is unchanged. The app shows "A revised estimate is available" with an itemised explanation. I can save the revision, which is linked to the original, and both stay visible.

### Story 5 — Record what I paid (P2)

As a user, I record a payment, optionally link it to the expense I already recorded, and allocate it to a saved estimate, without the app treating it as proof or counting it twice.

**Independent test:** Seed a saved FX-03 snapshot, then record payments with and without ledger expenses, allocate, void and reallocate.

1. Given a payment of 10,000.00 THB on 2026-01-25, when I record it and allocate it to the 2026-01-21 estimate, then the estimate shows "Payments you allocated: 10,000.00 THB" and "Remaining after your allocations: 0.00 THB (provisional)". It never says the Zakat is settled or accepted.
2. Given I also choose "Also record this as spending from my cash account", then exactly one ledger expense and one payment are committed in one transaction. A retry after a crash creates neither twice.
3. Given I link the payment to an expense I had already recorded, then the balance changes once, not twice.
4. Given a payment recorded without any ledger expense, then it is marked "Not reflected in your balances" so I can decide whether to record the spending.
5. Given a payment dated before the anniversary, then it is recorded but left unallocated by default, with a review note (DEB-03).
6. Given a payment in a currency other than the estimate's, then it can be recorded but not allocated; the allocation needs review because no conversion rule exists (D-03).

## Functional requirements

| ID | Requirement | PRD trace |
|---|---|---|
| FR-001 | Provide a Zakat planning section reachable from the ledger shell. Every planning screen shows a non-dismissible provisional banner with "Based on the assets and amounts you selected.", the policy ID, "Unapproved policy" and "Provisional planning estimate — not a ruling and not a certified obligation" (exact texts in [plan.md](plan.md#presentation-and-wording)). No other planning text says "you owe", "due date", "is due", "certified" or "eligible". Enable planning results only while the build is a synthetic-data prototype or an approved policy version is active. | §1, §3 release policy, FR-04, constitution IV–V |
| FR-002 | Build the 003 policy input from **confirmed** 002 history at one ledger revision: accounts, active operation revisions and movements, derived valuation adjustments, dated selection revisions with freshness, the active aggregation representation, and FX evidence. Drafts never contribute. Map 002 operation kinds to 003 movement kinds with the fixed table in [data-model.md](data-model.md); an unmapped kind becomes `unsupportedTransition`, never a guess. | §6 calculation interface, FR-01–03 |
| FR-003 | Show each account's dated scope history: selection mode, specified amount, effective date, rationale and freshness. Selection changes are made only through 002 selection commands; planning keeps no second selection store. A current selection never rewrites earlier dates. | FR-01, §3 |
| FR-004 | Record user-entered dated benchmark prices: date, price in THB minor units, quote unit (`fineGram` or `thaiBar965` from 003), source text (required) and `userSupplied = true`. Reject zero, negative, future-dated and over-precision prices. Warn that an ornament quote must not be entered as a bar quote. Corrections replace or retire a record with a reason; history is kept. | FR-06, NIS-03–05 |
| FR-005 | Use 002 FX evidence for foreign contributions, applying the 003 same-date rule. Show which rate each contribution used or is missing, and link to the 002 FX entry flow. Never carry a rate forward. | FR-06, FXR-01–02 |
| FR-006 | Show threshold comparisons per evaluation point: selected base or known subtotal, threshold, benchmark used with its date and age, classification, and the explicit statement that unobserved price movements were not assessed. | FR-04, NIS-05–06 |
| FR-007 | Show the timeline: hawl starts, interruptions, projected and reached anniversaries in Gregorian and Hijri with the convention ID, evidence quality and reasons. Use the PRD's separate indicators for tracking status, evidence quality and assessment result. Show "Anniversary reached—review values" while a reached anniversary has no saved snapshot. | FR-04, FR-05 |
| FR-008 | Explain every needs-review reason (003 RES-01 codes) and every planning input issue (this feature's codes) in Thai and English, with what information would resolve it. Any input issue makes the displayed result **Needs review**, whatever the 003 status. | FR-04, §3, Journey B |
| FR-009 | Record start-date assertions: exact date or date range; entered in Gregorian or Hijri (stored with both and the convention ID); evidence source (`recordedEvidence`, `recollection`, `estimate`); a required reason. Revisions are append-only and keep the prior version. Never default a start to registration, first import or an opening date. Keep system-inferred starts and user assertions separate and show conflicts. | Journey B, FR-04, HWL-02, HWL-09 |
| FR-010 | Pass only the active exact-date assertion to the 003 evaluator as a user assertion. A range is displayed with a provisional projected-anniversary window but is not an evaluator input (D-05). Changing or withdrawing an assertion never erases a recorded interruption. | Journey B, FR-04, HWL-09 |
| FR-011 | Recompute the evaluation for each `(ledger revision, planning revision, policy ID, as-of date)`. Publish only results computed for the current revisions; keep the previous result visible and marked as updating. Run the evaluation off the UI thread. An evaluation failure gives a planning-unavailable state; the ledger is unaffected. | FR-04, §7 recalculation, 002 FR-018 |
| FR-012 | For a reached anniversary, itemise every account: owned balance replayed **as of the anniversary date**, selection, contribution, conversion, last valuation date, source and unresolved items. Flag an included investment with no valuation on that date. Never let today's balance stand in for the anniversary. | FR-04A, Journey E 2–3 |
| FR-013 | Value corrections go through 002 commands (a dated valuation or reconciliation on the anniversary date). Planning stores no alternative balance. A user may instead confirm that the recorded value stands for the anniversary; that confirmation is stored in the snapshot as user-attested. | FR-04A, Journey E 5, constitution III |
| FR-014 | Save an immutable estimate snapshot per RES-03, plus the canonical inputs encoding, its SHA-256 digest, the ledger and planning revisions, the planning input issues and the per-account confirmations. Any status may be saved. The amount is labelled "Provisional estimate" (`dueProvisional`), "Illustrative — needs review" (`needsReview` with an amount), or replaced by a labelled known subtotal or no amount. | FR-04A, RES-03, §3 |
| FR-015 | Never edit or delete a saved snapshot because of later spending, corrections, selection changes, price changes or policy versions. The timeline shows saved snapshots next to the current evaluation. | §3 release policy, §4E, DEB-04 |
| FR-016 | When re-evaluating a saved anniversary gives a different digest or result, show "A revised estimate is available" with an itemised explanation by cause: ledger correction, benchmark change, selection change, assertion change, FX change or policy version. The user may save the revision, linked to the original; or withdraw a snapshot with a reason. Originals stay visible and explainable. | FR-04, §8, RES-03 |
| FR-017 | Record payments: amount, currency, effective-date evidence (002 rules), optional note, and an optional ledger link: none, an existing expense operation, or a new expense committed atomically with the payment. A payment is a user declaration, not proof of distribution or acceptance. Payments can be corrected or voided with history. | FR-02, FR-09, Journey E 6 |
| FR-018 | Allocate payment amounts to snapshots. Only same-currency allocations; the total allocated from a payment never exceeds it. Payments dated before the snapshot's anniversary stay unallocated by default with a review note. Show "Remaining after your allocations (provisional)", never an outstanding obligation. | FR-09, DEB-03–04 |
| FR-019 | Count a payment once. A linked expense is the only balance effect. A payment without a link has no balance effect and is labelled "Not reflected in your balances". One expense links to at most one active payment. | FR-09, FR-02 |
| FR-020 | Every planning write is a command with a stable ID, an expected planning revision (and, for snapshot saves, the expected ledger revision the evaluation used), a receipt checked first, and one database transaction. Results: committed, alreadyCommitted, needsReview, validationError, conflict or storageUnavailable; never partial. | §6, 002 FR-010, FR-018 |
| FR-021 | Add the planning tables by one additive, non-destructive migration from the current schema version, tested against a real database created by the previous schema, including failure, rollback and reopen. | §8 database upgrades, 002 FR-018 |
| FR-022 | Expose read-only `PaymentHistorySource` and `AssessmentReportSource` ports and the set of referenced policy IDs for 005. Ports never expose a certified result or an outstanding obligation. | FR-09, 005 D-10 |
| FR-023 | Provide Thai/English strings under the `zakatPlanning` ARB namespace. Update `test/release_scope_test.dart` deliberately: nisab/hawl/anniversary wording only in that namespace, never in routes, only used from planning presentation files, and only on screens that render the provisional banner. Revise the 002 `noCalculationNotice` text so it stays true. | FR-04, 002 ACC-15, constitution V |
| FR-024 | Keep all planning data and computation on device in the encrypted DB. No network, notification, log, analytics or crash payload carries planning content. No new dependency. | §6, constitution II |
| FR-025 | Make planning screens accessible: screen-reader labels for amounts and both calendar dates, enlarged text, and status cues that do not rely on colour. | §7 accessibility, constitution V |
| FR-026 | Treat outcomes that depend on declared investments as planning estimates (`declaredInvestment`). Add no investment data beyond what 002 records. | §3 bullet 3, INV-01–03, D-01 |

## Edge cases and required outcomes

- No benchmark price has been entered: comparisons show "Enter a dated gold price" and the status is **Needs review** (`missingBenchmark`). Bookkeeping is unaffected.
- A price older than 30 days at a point gives `missingBenchmark` for that point. Prices are never extrapolated.
- An account's balance is unknown on a date (unresolved observation coverage, missing opening): the base is unknown and the known subtotal is labelled. It is never zero.
- A selection is effective after a point: it does not apply to that point (SCO-03).
- A portfolio total and its holdings: only the active representation contributes (002 FR-006). An unreconciled representation switch is a planning input issue.
- Same-day date-only movements whose order could change the outcome give `chronologyUnknown`. The ledger still accepts entries.
- A date outside the 003 supported range (1900-01-01 to 2199-12-31) gives a typed planning issue, not a crash or a clamped date.
- Two anniversaries before the as-of date give two separate assessments; each can be saved separately.
- A device time-zone change never re-dates stored assertions, prices, snapshots or payments.
- A snapshot save races with a ledger write: the save returns `conflict(staleRevision)` and the user reviews the recomputed estimate. Nothing is saved from an outdated evaluation.
- A retried save, payment or combined payment-and-expense command after a crash returns the original receipt and creates nothing twice.
- A voided ledger expense that was linked to a payment leaves the payment recorded and flags it "Linked spending was voided"; the payment is not removed.
- A saved snapshot whose policy ID is unknown to this build (for example after a restore) is shown read-only with its saved values and a "Policy version not known to this build" note. It is not re-evaluated.
- The policy domain throws or rejects input: the planning section shows an unavailable state with a non-financial code; ledger screens work.
- A whole-dataset deletion (002) removes planning tables with the database. No planning data is kept elsewhere.

## Key entities

- **Planning input issue:** a planning-side reason that makes a displayed result needs review, separate from 003 reason codes (for example a representation switch that is not reconciled, or an out-of-range date).
- **Benchmark price record:** date, THB price, quote unit, unit mass, purity, source, user-supplied flag, replacement or retirement history.
- **Start-date assertion:** exact date or range, entered calendar, Gregorian and Hijri forms, convention ID, evidence source, reason, prior version, withdrawn state.
- **Planning evaluation:** the 003 result for one as-of date and revision pair, plus planning input issues and the display status. Derived; never stored except inside a snapshot.
- **Estimate snapshot:** an immutable record of one assessment with inputs, digest, contributions, benchmark and FX evidence used, threshold, formula, amount, rounding, status, reasons, issues, confirmations, policy and convention IDs, revisions, and an optional link to the snapshot it revises.
- **Snapshot annotation:** a withdrawal with a reason. Never a deletion.
- **Payment record:** amount, currency, date evidence, note, ledger link, revision history and void state.
- **Payment allocation:** amount of one payment assigned to one snapshot, with revision history.

These are domain concepts. The schema, IDs and transaction boundaries are in [data-model.md](data-model.md) and [plan.md](plan.md).

## Success criteria and acceptance evidence

| ID | Criterion | Evidence |
|---|---|---|
| ACC-01 | The adapter maps every 002 operation kind by the fixed table, excludes drafts, never produces zero for an unknown, and is deterministic for a ledger revision. | `flutter test test/zakat/planning_input_test.dart` |
| ACC-02 | Benchmark records validate, replace and retire as specified, and feed 003 thresholds exactly (FX-01, FX-13). | `flutter test test/zakat/benchmark_records_test.dart` |
| ACC-03 | Every 003 fixture FX-01 to FX-16, seeded **through `LedgerService` and the planning service**, gives the fixture's expected status, dates (Gregorian and Hijri), reasons, timeline and amounts. | `flutter test test/zakat/planning_fixtures_test.dart` |
| ACC-04 | Start assertions: exact, range, Hijri entry, revision, withdrawal, conflict, and no default start. | `flutter test test/zakat/start_assertion_test.dart` |
| ACC-05 | Recomputation is revision-bound: stale results are discarded, the previous result stays marked updating, and nothing mixes revisions. | `flutter test test/zakat/planning_service_test.dart` |
| ACC-06 | The anniversary review itemises balances as of the anniversary, flags unobserved investments and never uses today's balance. | `flutter test test/zakat/anniversary_review_test.dart` |
| ACC-07 | Snapshots are immutable, survive later spending (FX-09) and corrections, and reproduce from their stored inputs to the same digest and result. | `flutter test test/zakat/snapshot_test.dart test/data/planning_repository_test.dart` |
| ACC-08 | A changed input gives "revised estimate available" with an itemised cause list. Saving the revision links it, and both remain visible. Withdrawal keeps the original. | `flutter test test/zakat/snapshot_test.dart` |
| ACC-09 | Payments and allocations: count-once, same-currency only, no over-allocation, advance payments unallocated, voided link flagged, "remaining after your allocations" only. | `flutter test test/zakat/payments_test.dart` |
| ACC-10 | Fault injection before and after the receipt, between the ledger and planning rows of a combined command, and after commit before acknowledgement leaves old-or-new state only, with no duplicate on retry. | `flutter test test/data/planning_transaction_test.dart` |
| ACC-11 | Migration from the previous schema version preserves every row, trigger and constraint, passes `foreign_key_check`, and rolls back on injected failure to an openable previous version. | `flutter test test/data/migrations_planning_test.dart` |
| ACC-12 | The 005 ports return the documented views and never a certified result or an outstanding obligation. | `flutter test test/zakat/planning_ports_test.dart` |
| ACC-13 | The updated release-scope test passes and enforces the planning wording rules. Widget tests show the provisional banner, with all three labels, on every planning route in both languages. | `flutter test test/release_scope_test.dart test/presentation/zakat_planning_test.dart` |
| ACC-14 | No new dependency; no network, notification or logging of planning content; `flutter analyze` and the whole host suite pass. | `flutter analyze`; `flutter test` |
| ACC-15 | Planning journeys (stories 1–5) run on the Android API 36/24 emulators and the iOS 18.6 simulator, labelled emulator-substituted. | **Deferred.** |
| ACC-16 | VoiceOver/TalkBack, enlarged text and native Thai review of the planning screens and wording. | **Deferred human gate.** |
| ACC-17 | Usability with clearly labelled simulated histories (PRD §9): participants explain their hawl status, the start-date uncertainty and the provisional estimate. | **Deferred human gate.** |
| ACC-18 | The owner records al-Majmūʿ citations and approves a policy version and fixtures (003 T003, PRD §3) before any non-provisional result is shown. | **Deferred human gate.** Stays open. |

ACC-01 to ACC-14 show that the code executes an unapproved proposal on synthetic data. They do not show that any result is religiously correct, nor that the feature is ready for real data.

## Open decisions

| ID | Decision | Current handling | Owner / gate |
|---|---|---|---|
| D-01 | **Scope conflict.** `/AGENTS.md` (workspace root) says personal money only: cash, personal bank balances and spendable fiat e-wallets. PRD v1.1 §2 and constitution I include user-declared investments. | Follow 003 D-SCOPE-01: investments that 002 already records contribute only as planning estimates or `needsReview` (INV-02). No investment feature beyond 002 is added. Neither document is modified here. | Product owner reconciles AGENTS.md and PRD. |
| D-02 | Schema version ordering between 004 and 005. | Default: 004 lands first as schema v2 and 005 renumbers to v3. Rule for either order in [data-model.md](data-model.md#schema-version-ordering). | Implementer confirms at landing. |
| D-03 | Payment currency conversion and allocation rules. | Same-currency allocation only. A foreign-currency payment can be recorded but not allocated. Remaining amounts are provisional. | Reviewer (PRD FR-09 "approved payment-conversion and allocation rules"). |
| D-04 | Advance payments (ta'jil, DEB-03). | Recorded, unallocated by default, with a review note. The user may allocate explicitly; the allocation is labelled needs review. | Reviewer (003 D-POL-09). |
| D-05 | Whether a date-range assertion can feed the evaluator (for example its earliest or latest date). | Not fed. Stored and shown with a provisional anniversary window; status stays `startUnknown`. Needs a 003 policy rule first. | Reviewer and 003 owner. |
| D-06 | What confirms an investment value at the anniversary. | A 002 valuation dated on the anniversary, or an explicit user confirmation stored as user-attested in the snapshot. | Product owner and reviewer. |
| D-07 | Restricted or disputed account flags (PRD FR-01) do not exist in 002. | `restrictedOrDisputed` is never produced here. Adding a flag is a 002 extension. | Product owner. |
| D-08 | Anniversary reminders and notifications (PRD FR-08, Journey E 1). | Out of scope. The planning section keeps the dates and tasks visible. | Later increment. |
| D-09 | Restoring a backup whose snapshots reference a policy ID unknown to the build (005 V6). | Restorable when the schema is supported. Such snapshots are read-only and not re-evaluated. 005 may treat unknown policy IDs as compatible. | 005 owner confirms. |
| D-10 | SHA-256 source for the inputs digest. | Shared in-repo `core/crypto/sha256.dart`, specified by 005 T002. Whichever feature lands first implements it; no package (005 D-11). | User (package policy). |
| D-11 | 002 operation kinds with no 003 movement kind (for example linked reversals). | Mapped to `unsupportedTransition` on that date. A reviewed mapping can replace this. | 003 owner and reviewer. |
| D-12 | Nisab/hawl summary on the ledger overview (PRD FR-04 dashboard). | Not in this increment. The overview has only a planning entry tile without planning terms. | Product owner, after the release-scope change is reviewed. |
| D-13 | **Deliberate change to 002 ACC-15.** The 002 release-scope test bans nisab/hawl wording everywhere. | Allowed only in the `zakatPlanning` namespace with provisional labels, enforced by the updated test. Needs an independent review (T024). | Product owner and reviewer. |
| D-14 | All 003 policy decisions D-POL-01 to D-POL-10 (benchmark metal, provider, windows, investments, attested starts, receipts, price-only crossings, calendar, debts, completion time). | Inherited unchanged. Results stay provisional. | Shafi'i reviewer (003 T003). |
| D-15 | Device, accessibility, Thai-language and usability validation. | Deferred per the 2026-10-17 user decision. Emulator evidence substitutes devices for the prototype; human gates stay open. | User. |
| D-16 | Wording for `dueProvisional` and the Thai terms for nisab, hawl and anniversary. | English "Provisional estimate"; Thai to be reviewed by a native reader. | Product owner and native reviewer. |

## Scope exclusions

- Certified results, approved policy versions and scholar review (human gate).
- Price or FX feeds, provider licensing and Supabase distribution.
- Reminders, notifications and onboarding changes.
- Reports, CSV/PDF exports, backup and restore (005).
- Payment receipt attachments until 005's `attachments` table exists.
- New investment, gold-holding, business or other asset features.
- Multiple jurisprudence profiles, family or shared records.
