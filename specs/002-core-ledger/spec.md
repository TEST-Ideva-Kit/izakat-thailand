# Feature specification: Personal money ledger

> **Scope update 2026-11-08:** This document records the earlier prototype baseline. [Feature 006](../006-android-slip-automation/spec.md), PRD v1.2 and constitution v3.0.0 govern upcoming identity/network exceptions, Pro automation, app lock and validated OCR auto-posting. Existing implementation/evidence below is not rewritten or claimed complete by that decision. Reconcile conflicting contracts/tests before implementing 006.

**Feature ID:** 002-core-ledger  
**Created:** 2026-10-04  
**Status:** Draft for technical planning; not implemented  
**Branch:** No feature branch created by this specification  
**Source:** [PRD v1.1](../PRD.md), especially FR-01–03, FR-05–06 and sections 6–9  
**Governance:** [Constitution v2.0.0](../../.specify/memory/constitution.md)

**User need:** Record personal money in and out easily, including monthly DCA, and retain trustworthy local history for later nisab, hawl, and anniversary workflows.

## Increment boundary

Deliver a testable offline ledger prototype: accounts, explicit inclusion choices, entries, templates, linked transfers, dated valuations, reconciliation, corrections, and persistent history. Use Flutter for both target platforms under the constitution; technical storage, state-management, and package choices belong in the next plan.

This increment does not implement nisab comparisons, Hijri start-date discovery, hawl transitions, anniversary calculations, payment allocation, OCR, photo discovery, reminders, PDF/CSV exports, or backup/restore. Those remain subsequent PRD requirements, not removed product scope. A Zakat payment may be recorded as ordinary spending here, without claiming an assessed obligation or linking a payment record.

No cloud financial API, login, investment price feed, issuer verification, company profile, or brokerage connection is included. Public-data integration is not needed to validate bookkeeping. Until backup/recovery and production gates are delivered, use synthetic data for distributed prototype testing and identify the prototype clearly.

## User scenarios and testing

### Story 1 — Set up my accounts and see what I selected (P1)

As a saver, I can add my accounts, record the amount I own, and decide which amounts to use later for Zakat planning without proving the identity of a fund.

**Independent test:** Complete setup offline and relaunch; verify owned balances, explicit choices, and separate totals.

1. Given cash 40,000 THB, a fund 120,000 THB, and stocks 9,000 THB, when their dated opening values are confirmed, then recorded wealth is 169,000 THB.
2. Given all three are explicitly full balance, then the selected amount is 169,000 THB and labelled user-selected. Given investments are undecided, then the known selected subtotal is 40,000 THB and is visibly incomplete.
3. Given a joint account of 100,000 THB with a 50% owned share, when the user confirms the derived owned value, then the ledger stores 50,000 THB with derivation evidence; no later aggregate halves it again.
4. Given a portfolio total and its individual holdings, then the user must choose one counting representation before an aggregate includes them. The alternative representation remains visible and contributes no duplicate value.

### Story 2 — Record income and expenses quickly (P1)

As a user, I can record routine money movement with few inputs and use my own categories and templates.

**Independent test:** Post a bonus and expense offline, filter the history, and verify the same values after relaunch.

1. Given Story 1 balances, when a 300,000 THB bonus is confirmed into cash, then cash is 340,000 THB and recorded wealth is 469,000 THB; no hawl date is inferred.
2. Given that balance, when a 200 THB expense is confirmed, then cash is 339,800 THB and recorded wealth is 468,800 THB. Period totals show income 300,000 and spending 200, excluding opening values.
3. Given a recurring salary template, when its next date arrives, then no balance changes until the user confirms a draft. The user can change or dismiss it.
4. Given a saved entry and a repeated submission of the same operation, then there is exactly one entry. Two intentionally separate identical purchases remain possible.

### Story 3 — Move money into investments without duplicate spending (P1)

As a monthly DCA investor, I can transfer between accounts and see fees separately.

**Independent test:** Transfer 5,000 THB from cash 340,000 to a fund 120,000 while stocks remain 9,000; inspect balances, totals, edits, and cancellation.

1. Without fees, cash becomes 335,000 and the fund 125,000. Total remains 469,000; transfer principal is absent from income/expense totals.
2. With a separately confirmed 50 THB fee paid from cash, cash is 334,950 and total is 468,950; expense total increases by 50 only.
3. If source and destination have different inclusion choices, the selected amount may change, with an explanation. No hawl start or reset is created.
4. If the app is interrupted during confirmation, or a transfer is corrected or voided, then both sides and any associated fee operation remain consistent. No orphan side or duplicate retry is visible.
5. If the other account is owned but untracked, the movement is labelled an incomplete transfer and excluded from income/expense totals. The tracked-account total can change; whole-wealth completeness is not claimed.

### Story 4 — Update values and reconcile discrepancies (P1)

As an investor, I can enter a new owned value rather than work out an adjustment myself.

**Independent test:** Reconcile a known transfer sequence with a new total, then repeat with uncertain same-day coverage.

1. Given the fund is 125,000 after DCA, when I confirm a value of 128,000 including that transfer, then the account becomes 128,000 through a +3,000 valuation adjustment. It does not become 253,000; cash-income totals do not change.
2. Given a specified contribution of 80,000, when the owned balance changes, then that contribution becomes stale until reconfirmed. It is neither scaled nor silently treated as current.
3. Given a full sale of a holding recorded at 128,000 for gross proceeds 130,000, when I confirm the sale and a 100 THB fee paid from proceeds, then a +2,000 valuation adjustment, a 130,000 transfer, and a 100 expense leave the investment at zero and cash increased by 129,900. No residual investment value or second income appears.
4. Given an actual bank balance differs from the ledger, I can correct a transaction or confirm a dated adjustment with a reason. The adjustment does not prove balances before its date.
5. Given a valuation and transfer share a date without known time or coverage, the app requests which movements are included. Until resolved, it does not silently double-count or publish a reconciled balance as certain.

### Story 5 — Correct mistakes without losing history (P1)

As a user, I can correct or void an entry and understand the effect on my balances.

**Independent test:** Backdate an edit, revise a selection, and relaunch; inspect original versions, corrected totals, and unresolved evidence.

1. Given an incorrect expense, when I correct or void it, then active balances and period totals reflect the correction and prior details remain in revision history.
2. Given a past entry is corrected, then affected later balances are recalculated; confirmed valuation targets remain dated observations, and their derived adjustments or conflicts are revised transparently.
3. Given an inclusion or ownership choice changes today, earlier choices remain intact. A correction to a historical mistake records the effective date, reason, and previous version.
4. Given date-only entries, the display order is stable but not labelled their real intraday order. Device timezone changes do not rewrite historical dates.
5. Given an account with history, archiving hides it from routine entry choices without discarding history or silently excluding its remaining balance from totals.

## Functional requirements

| ID | Requirement | PRD trace |
|---|---|---|
| FR-001 | Allow one local personal profile without registration, in Thai or English. Explain local storage and prototype limitations. | Journeys A, §9 |
| FR-002 | Support named cash, bank, fiat e-wallet, and investment accounts; optional descriptive investment subtype/ticker. Do not verify holdings or permit unsupported asset types through a generic category. | FR-01 |
| FR-003 | Store owned opening amounts, currency, effective date, and source. Optional whole-value/share evidence is converted once. Ownership changes require explicit dated adjustments. | FR-01 |
| FR-004 | Require full, specified amount, excluded, or undecided selection. Specified amounts must be nonnegative and no greater than the owned balance. Retain dated choices and optional rationale. | FR-01 |
| FR-005 | Show recorded wealth separately from selected amounts and known subtotals. Expose undecided, stale, untracked, and conflicting records; user exclusion is not an exemption ruling. Use the required user-selection label. | FR-01, FR-04 |
| FR-006 | Let users explicitly group portfolio totals and holdings as alternative representations and choose the counting representation. Apply it consistently to both wealth and selection totals. Never infer grouping from a ticker. | FR-01, Journey D |
| FR-007 | Record positive entry magnitudes with explicit income, expense, transfer, refund/reversal, reconciliation, or valuation type; no ambiguous sign-based classification. Support categories, notes, and source/confirmation status. | FR-02–03 |
| FR-008 | Default quick entry to a visible editable current date and recent account. Provide editable reusable templates that only prefill drafts. Drafts never affect balances. | FR-02 |
| FR-009 | Provide history filters by date, account, type, and category, with income/expense summaries excluding transfers, opening values, and adjustments. Link refunds/reversals to their original entry where known and prevent duplicate adjustment. | FR-02 |
| FR-010 | Commit linked own-account transfer movements atomically. Record fees as separate expenses associated with the transfer. Apply the same integrity to corrections, voids, and retries. Reject a transfer to the same account. | FR-02, §6 |
| FR-011 | Retain both amounts and the effective exchange rate for a cross-currency transfer. Never add different currencies directly. Missing reporting-currency conversion produces currency subtotals and an incomplete aggregate, never zero. | FR-02, FR-06 |
| FR-012 | Capture manually supplied dated FX conversion evidence, including source; identify it as user-supplied. Do not infer historical FX from today's rate. Automated feeds and policy freshness approval are later work. | FR-06 |
| FR-013 | Flag untracked-owned-account transfers as incomplete. Resolve them by linking the missing side without creating a second movement. Investment sales follow the valuation/transfer/fee sequence, with an explicit value removed for partial sales. | FR-02 |
| FR-014 | Record a valuation or reconciliation as a new total at a point in time and derive its difference from the covered ledger history. Identify included same-day movements; unresolved coverage remains a review item. No interpolated market values or cash-income labels. | FR-03, FR-05 |
| FR-015 | Invalidate specified contributions when affected balances change, including backdated corrections. Show stale contributions separately from any current known subtotal until reconfirmed. Missing selection history remains incomplete. | FR-01 |
| FR-016 | Preserve effective local date, timezone, source, and whether time is known. Use known instants where supplied and stable display IDs otherwise. Date-only order is not evidence. Future planned entries stay drafts. | FR-02, FR-05 |
| FR-017 | Retain original and revised confirmed records with reason and effective date. Recompute affected active history without rewriting observations or selection history silently. Distinguish correction, void, and actual reversal. | FR-01–03, FR-05 |
| FR-018 | Keep all financial operations and persistent records on-device, encrypted at rest. No financial payload or cloud login is required. Support offline relaunch, safe writes, and retry idempotency without relying on amount/date deduplication. | §6–8 |
| FR-019 | Archive accounts without destroying or removing remaining balances. Provide explicit confirmed local dataset deletion, clearing app-managed financial data and temporary files while explaining that original photos and exports are separate. | FR-10 |
| FR-020 | Support accessible Thai/English core journeys, local formatting, and explicit confirmation of ambiguous imported/pasted dates. Avoid exposing content in logs, diagnostics, notifications, or automatic OS backups. | FR-05, §6–7 |
| FR-021 | Keep the ledger usable without assessment policy approval. Do not show a definitive nisab/hawl/due status or a production Zakat calculation in this increment. | §3, §9 |

## Edge cases and required outcomes

- A transfer amount, fee, balance, or FX value must not lose precision through binary floating-point rounding. Validate currency precision at entry; document conversion rounding in the technical plan.
- Negative asset balances, short positions, and margin borrowing are outside v1. If an opening value, expense, transfer including fees, valuation, or correction would create a negative asset balance in known history, keep the attempted change pending for correction or review without altering confirmed balances. Explain the discrepancy and allow correction of missing or mistaken records; never silently clamp it to zero or treat it as a Zakat deduction. Unknown same-day ordering remains a chronology review issue rather than an invented overdraft. Other accounts and ordinary valid entries remain usable.
- A deliberately confirmed zero valuation differs from an unknown value. Do not use a zero default for missing inputs.
- An adjustment that already includes spending must not cause that spending to be deducted again. Make coverage explicit before posting conflicting history.
- Repeated confirmation after a crash must complete once. A failed write must leave the prior confirmed state intact. Planned migration tests must cover the first schema upgrade as well as initial creation.
- An unavailable encryption key or unreadable database must produce a recoverable error state, not silently create an empty replacement dataset or show zero wealth.
- An inclusion change is not an automated religious event. A stale selected amount may still be inspected historically but is not a complete current base.
- A change of device timezone or calendar display does not change previously captured dates. Hijri policy conversion is deferred; preserve enough input evidence for that later feature.
- Entry deletion is an auditable void; explicit whole-dataset deletion actually removes local financial records. These actions must have distinct explanations.

## Key entities

- **Account:** supported type, nickname, currency, owned opening value, dated ownership evidence, archive status, and aggregation group when applicable.
- **Ledger operation:** stable operation identity, entry type, amounts, account movements, effective date/time precision/timezone, source, confirmation state, category, and note.
- **Transfer:** one operation joining owned source/destination movements, optional fee, original currencies/rate, and completeness status.
- **Valuation/reconciliation observation:** declared target balance, effective date, source/reason, included movements, derived difference, and review status.
- **Selection history:** account, full/specified/excluded/undecided choice, dated amount when relevant, rationale, and freshness state.
- **Revision:** original record, replacement/void, reason, recorded-at time, and effective-date change. Recorded-at time must not masquerade as transaction time.
- **Entry template:** editable reusable fields and optional recurrence; never a posted financial event by itself.

These are domain concepts, not a database schema. IDs, storage migrations, transaction boundaries, encryption/key recovery, and derived-view invalidation belong in the technical plan.

## Success criteria and acceptance evidence

1. All five story suites and edge-case fixtures pass on iOS and Android, including an offline cold restart. Every balance and subtotal agrees with decimal-safe expected values.
2. Fault injection before/during/after transfer writes, edits, and retry acknowledgement demonstrates zero duplicate or partially confirmed operations; test evidence names the failure points.
3. Inspect device storage, diagnostics, OS backup configuration, and network traffic using labelled synthetic records. No financial content leaves the device or appears unencrypted in app-managed persistent files.
4. At least 80% of recruited prototype participants enter a routine expense unaided within 15 seconds after onboarding, and 80% distinguish recorded wealth from selected amounts and understand that eligibility is not verified. These PRD targets remain unmeasured until the study is run; declare sample size and procedure before recruitment.
5. Core journeys work with VoiceOver/TalkBack and enlarged text in both languages, with no color-only review indicators.
6. Dashboard is usable within 2 seconds for 10,000 entries on reference devices fixed in the plan. Recalculation completes within 3 seconds or keeps the interface responsive with visible progress.

Document acceptance results separately from specification completeness. A passing ledger increment cannot satisfy the full PRD production release gates.

## Decisions for the technical plan

- Encrypted database, key lifecycle, app-lock fallback, deletion verification, and unavailable-key handling on both platforms.
- Supported OS versions/reference devices, decimal representation, currency precision/FX rounding, and migration strategy.
- Atomic operation model, crash/retry identity, revision replay, valuation coverage, and backdated dependency invalidation.
- Explicit portfolio grouping UX and representation-switch reconciliation so existing transactions are not counted twice.
- Offline UX/state management, accessibility/localization validation, test harness, and consented synthetic-data usability study.

No religious or public-provider decision is silently resolved here. Neither an exact package choice nor implementation tasks are approved by this feature document alone.
