# T006–T015 pure-domain gate: evidence

**Recorded:** 2026-10-11 (updated the same day after three independent reviews; findings F1–F12, N1–N5 and R1–R4 below; the third review approved the gate)
**Scope:** `apps/mobile` pure-Dart ledger domain only (`lib/core/**`, `lib/features/ledger/domain/**`), with synthetic data. This is domain evidence. It is not persistence, repository, device or UI acceptance, and it does not compute or imply any Nisab, Hawl or Zakat result. Nothing was committed. No `tasks.md` checkbox was changed.

**Gate note:** The formal DAG makes T006 onward depend on the open T005 device/security gate. The user told us to implement the domain ahead of that gate. Until T005 closes, these results do not close any Phase 2 task.

## Toolchain

Flutter 3.47.7 (stable, framework `abaf9c5237`), Dart 3.13.5. We used the vendored SDK at `.tooling/flutter`. No packages were added or changed.

## Commands and results

| # | Command (from `apps/mobile`) | Result |
| --- | --- | --- |
| 1 | `flutter analyze` | No issues found |
| 2 | `flutter test test/domain` | 214 passed, 0 failed |
| 3 | `flutter test` (whole package, including the platform/data lanes owned by another agent) | 320 passed, 0 failed |

Domain tests per file:

| File | Tests | Task |
| --- | --- | --- |
| `test/domain/money_test.dart`, `effective_date_test.dart`, `accounts_selection_test.dart`, `aggregation_test.dart` | 86 | T006–T009 (already there; still passing) |
| `test/domain/entries_test.dart` | 24 | T010 |
| `test/domain/transfers_test.dart` | 20 | T011 |
| `test/domain/replay_test.dart` | 23 | T012 (also covers T011's resolution by observation) |
| `test/domain/sales_test.dart` | 14 | T013 |
| `test/domain/revisions_test.dart` | 16 | T014 |
| `test/domain/ledger_invariants_test.dart` | 11 | T015 |
| `test/domain/review_findings_test.dart` | 20 | Review findings F1–F12, N1–N5 and R2–R4, one regression test each |

The shared fixtures and the seeded generator are in `test/fixtures/ledger_cases.dart`.

## Seeded invariant suites (T015)

- **Generator:** `SeededRandom`, a xorshift32 written in Dart. No package is used.
- **Fixed seeds:** `1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233, 377, 610, 987, 1597, 2584, 4181, 6765, 10946, 20260411, 424242, 777, 31337, 99991`. These are in `fixedSeeds`.
- **Regression seeds:** none so far, because no seed has ever failed. If one fails, the test's failure reason prints it. Add it to `regressionSeeds` and never remove it. Every run uses `fixedSeeds` plus `regressionSeeds`.
- **Generated ledgers:** 25 seeds × 40 steps. 800 commands were admitted and 101 were rejected by validation or admission, giving 900 revisions in total; 8 legs end up absorbed by the late wallet opening. Admitted by kind: entry 272, transfer 104, void 101, observation 65, sale 62, transfer reversal 54, linked refund/reversal 46, entry correction 41, untracked transfer 30, transfer correction 14, untracked resolution 11. Rejected by code: negativeBalance 48, beforeOpening 37, dependentRecords 16.
- **How the generator works:** it uses four THB accounts with random openings; the wallet opens on 15 March, so earlier postings to it exercise the before-opening path, and half of the transfers confirm (per account, wallet only) that the wallet's later opening already includes their leg. Steps cover income and expense, linked refunds and reversals, transfers with optional fees, untracked endpoints and their resolution (with or without confirming that a later opening includes the transfer), paired transfer reversals, observations, full and partial sales, corrections that change type, account, amount or date, corrected transfer destinations, and voids. Dates are date-only or instants. Every command goes through its planner and then `admit`. An observation or sale lists every same-day movement on its account. Later movements avoid account-days that already have an observation; corrections that land on such a day are rejected by admission.

Invariants checked for every seed:

1. Generating twice from the same seed gives the same revision tokens.
2. Replay ignores input order. For 3 seeded shuffles of history and accounts, all balances at the probe dates, contributors, adjustments and issues are identical.
3. Admitted ledgers have no known negative balance, no chronology doubt and no unresolved, cyclic or contradictory coverage.
4. Conservation is checked after every admitted step, not only at the end. Closing balances − openings = net income − net expense + transfer principal (non-zero only for untracked endpoints) + derived valuation adjustments after each account's opening − movements already included in a later opening. The last term is computed in the test helper directly from `openingOrder` over current revisions, not from replay's own `absorbed` list, so a wrong absorption inside replay shows up as a gap. Cash flow is complete.
5. Every complete transfer's principal legs sum to zero; an untracked transfer has exactly one tracked leg. The only fee movement equals the recorded fee.
6. Each operation counts once, through its current revision. Each audit trail is an unbroken parent chain with reasons.
7. Voiding every non-opening operation (dependents first) returns wealth to the openings and empties cash flow. History only grows.
8. Correcting an expense and then undoing the correction restores every balance. A specified selection still goes stale, unless a later observation leaves the balance anchored and unchanged.
9. Same-day order: a brute-force oracle tries every order consistent with known instants, with up to 5 items × 8 rounds per seed, including rounds that start from an already negative stored balance (floor = that starting balance). Its verdict ("below the floor in every order" vs "in some order") must match `negativeBalance` vs `chronologyUncertain`. The verdict must also stay the same under three different assignments of operation IDs.
10. Idempotency: a retry has the same digest and gets the saved receipt back even at a stale revision. A changed payload under the same ID is a conflict. An identical payload under a new ID becomes a distinct operation.
11. Purity: every file under `lib/core` and `lib/features/ledger/domain` (16 files) imports only relative paths or `dart:core`/`dart:collection`/`dart:math`. Nothing imports Flutter, `dart:io`, `dart:ui`, Drift, SQLite or network code.

**Mutation checks:** We broke the code on purpose, confirmed that tests fail, then restored it. Treating "possible" as "known" in the intraday-risk check made the ID-order test fail. Flipping the sign of the derived adjustment made the conservation invariant fail. Disabling the dependent-fit check (F2/F3) made F2, F3 and the step-wise conservation invariant fail (seed 3, step 20), so the generator finds that class of defect by itself. Making replay count pre-opening legs into the opening value while omitting them from `absorbed` (an internally consistent wrong absorption) made the step-wise conservation invariant fail (seed 34, step 9). By reasoning (not run): the earlier helper, which subtracted replay's own `absorbed` list, would have passed that mutation.

## Independent review findings

Each finding has a regression test in `test/domain/review_findings_test.dart`, ported from the reviewer's probes. Each test was run and seen to fail before its fix.

| Finding | Test | Fixed |
| --- | --- | --- |
| F1 movements before the active opening counted on top of it | `F1 movements dated before the active opening go to review and are absorbed by the opening` | Yes. Planners return `beforeOpening` for review; replay and `ownedBalanceAt` treat an opening as an anchor that already includes everything earlier. |
| F2 corrected original ignores linked reversal direction/currency | `F2 a correction must keep linked reversals’ direction and currency` | Yes. Dependents must match the corrected type's direction and the original currency; an other-currency offset makes `remainingReversible` unknown. |
| F3 transfer reversal endpoints not rechecked after correction | `F3 transfer reversals must still mirror the corrected transfer` | Yes. |
| F4 resolution ignores linked reversals | `F4 resolving an untracked transfer with linked reversals stays pending` | Yes. `dependentRecords`. |
| F5 superseded selection still governs on other dates | `F5 a superseded selection never governs once its correction applies, whatever its date` | Yes. |
| F6 instants contradicting local-date order covered silently | `F6 instants that contradict local-date order are a coverage contradiction` | Yes. |
| F7 stale rebase after correcting a resolved transfer | `F7 correcting a resolved transfer keeps the including opening as the anchor` | Yes, by design change: the opening is never rewritten (decision 8), so nothing can go stale. |
| F8 switch-day posts unreconcile a switch | `F8 posts on the switch date do not unreconcile the switch` | Yes. |
| F9 same-day post into an observed day admitted | `F9 a same-day post into an observed day asks for coverage first` | Yes. |
| F10 unlabelled BE-range year auto-resolved | `F10 unlabelled Buddhist-era-range years always need confirmation` | Yes. |
| F11 opening-vs-transfer by date only | `F11 a known earlier same-day opening predates the transfer` | Yes. |
| F12 supplied rate accepted for same-currency transfer | `F12 a supplied rate is rejected for same-currency transfers` | Yes. |

One extra gap found while extending the generator: a sale's proceeds transfer could be transfer-reversed. It is now rejected (`invalidLink`); a sale is corrected or voided as a bundle. Test: `sales_test.dart` "a sale bundle is corrected or voided, never transfer-reversed".

### Second review

| Item | Test | Fixed |
| --- | --- | --- |
| N1 same-day date-only movement silently counted after an opening (double deduction at onboarding) | `N1 same-day movements of unknown order need explicit opening coverage` | Yes. An opening now needs explicit coverage for same-day movements of unknown order, like an observation; confirmed instants still order items. The F1 test now expects `unresolvedCoverage` for the same-day case. |
| N2 a second active opening silently re-anchored | `N2 a second active opening is a visible conflict and is rejected by the planner` | Yes. Replay reports `conflictingOpening` (account plus opening IDs) and the account is unknown at every date in both replay and `ownedBalanceAt`; wealth is incomplete. New `planOpening` / `buildOpeningRevision` reject a second opening with `openingExists` (use an ownership adjustment or an observation instead), and openings can be corrected through `planRevision`. |
| N3 guard: coverage checks must not block other days or accounts | `N3 coverage checks never block other days or accounts` | Already correct; kept as a regression guard. |
| N4 backfilled transfer into a later opening had no confirm path | `N4 a backfilled transfer into a later opening can confirm the opening includes it` | Yes. `TransferPayload.confirmRebase` lets a leg before an opening be linked and absorbed. |
| N5 observation before an opening ignored pre-opening movements | `N5 pre-opening history stays visible before the opening date` | Yes, using the reviewer's preferred option: movements before the opening count in balances dated before it and are absorbed only from the opening on. Conservation and replay stay consistent: the step-wise conservation invariant ignores adjustments of observations ordered before the opening. |
| Item 5: data-model wording | — | `data-model.md` "Resolving an untracked own-account transfer" now describes link-and-absorb. |

### Third review (approved; non-blocking follow-ups)

| Item | Test / evidence | Fixed |
| --- | --- | --- |
| R1 conservation helper reused replay's absorbed list | Mutation check above (seed 34, step 9) | Yes. The absorbed term is now computed independently in `conservationGap`. |
| R2 moving an opening silently absorbed or released movements | `R2 the preview lists movements newly absorbed or released by moving an opening` | Yes. `CorrectionPreview.newlyAbsorbed` and `released`. |
| R3 opening coverage could list non-movement IDs | `R3 opening coverage may list only movements of that account or pending IDs` | Yes. `buildOpeningRevision` rejects coverage naming an existing active operation that is not a non-opening movement of the account (`coverage`/`invalidLink`). IDs of commands not yet posted stay allowed (decision 2). |
| R4 one confirmRebase flag covered every touched account | `R4 confirmRebase applies only to the named accounts` | Yes. `TransferPayload.confirmRebaseAccounts` is a set of account IDs, part of the payload digest; only those accounts' legs may be placed before their opening. |

Two older tests were changed because their expectations were the behaviour the review rejected: the rebase test in `transfers_test.dart` (the opening is no longer rewritten) and two coverage tests (`replay_test.dart`, `revisions_test.dart`) that expected a same-day post or correction into an observed day to be admitted. The `aggregation_test.dart` explained-switch fixture now reconciles as of the day before the switch.

## Verify/done status per task (domain level only)

| Task | Domain evidence | Not covered here |
| --- | --- | --- |
| T010 | Done at domain level. 169,000 + 300,000 = 469,000, then a 200 expense gives 468,800. Template occurrences become drafts and never change balances. A linked 200 refund on a 1,000 expense gives net expense 800, counted once and not as income. An unlinked refund needs a classification. Reversals are dated, linked and capped at the unreversed amount. Two identical purchases with different command IDs are both valid. Drafts, openings, valuations and transfer principal never enter cash flow. | Encrypted draft persistence and UI (T019, T026–T028). |
| T011 | Done at domain level. Same-account transfers are rejected. Principal is conserved. 10,000 + a 25 fee reduces wealth by 25 only. 3,500 THB / 100 USD + a 10 THB fee keeps both amounts, an implied rate of 35 THB/USD and the fee. A missing counter-amount stays a review item. A missing dated reporting rate gives an incomplete total, with no carry-forward. An untracked endpoint flags whole wealth as incomplete. It is resolved on the same operation: an opening before the transfer, a confirmed statement that a later opening already includes it, or a covering observation; anything else (including active linked reversals) stays pending. Reversals are paired and capped. | Atomic commits across legs on real storage (T017, T021). |
| T012 | Done at domain level. 100,000 + 10,000 against a 115,000 target derives +5,000. Correcting the transfer to 8,000 derives +7,000 with the target unchanged. Same-day include/exclude and known instants are handled, transfers are indivisible nodes, and multiple same-day observations need an explicit order. Coverage cycles and date/instant contradictions are caught. A backdated same-day movement into an observed day is sent back for explicit coverage instead of landing on one side; stored history in that state stays unresolved. Later observations do not cure earlier gaps. Known negatives stay pending without writing anything. ID order cannot create an overdraft, and an uncertain order stays a review item. | Projection publication and revision-bound queries (T018). |
| T013 | Done at domain level. A full sale of a 128,000 holding for gross 130,000 with a 100 fee leaves 0 in the investment and +129,900 in cash. A partial sale (100,000, 20,000 removed, gross 22,000, fee 100) leaves 80,000 and +21,900. Each sale is one revision; voiding it reverts all its parts. The gain is a valuation adjustment, never income. Net-only proceeds need a confirmed fee. A missing removed value or missing cross-currency proceeds stays a review item. | Bundle atomicity on real storage (T017). |
| T014 | Done at domain level. Correction, void and actual reversal are distinct. Original revisions, reasons and effective dates are immutable. A correction to covered history re-derives the adjustment while the target stays fixed. Selection invalidation is targeted. The preview lists affected accounts, the `affectedFrom`/`affectedUntil` period, changed adjustments, invalidated selections and new or cleared issues, and it never writes. An archived account keeps its balance and history, and its entries stay correctable. | The preview is not yet revalidated on submit through the service (T019). Audit/archive UI (T033). |
| T015 | `flutter test test/domain` passes. The seeded permutation and conservation suites pass, failing seeds are persisted, and the purity check passes. | Persistence, migrations, device and performance evidence (Phase 3–5). |

## Design decisions made where the documents left room

1. A new operation's logical ID is its command ID. A retry can never create a second operation, and an identical entry with a new command ID stays separate.
2. Domain planners return `PlannedRevisions` or `PlanRejected`. A separate `admit(plan, context)` step, which every caller applies (including the generator and previews), blocks only *new* `negativeBalance`, `chronologyUncertain`, `unresolvedCoverage`, `coverageCycle` and `coverageContradiction` issues, so other accounts stay usable beside an existing review item. Coverage is made explicit before posting: to post a same-day movement into an observed day, first revise the observation to include or exclude the pending command's operation ID (coverage may name an ID that does not exist yet), then post it.
3. Intraday risk: date-only items have unknown order, and equal instants have unknown order among themselves. "Known negative" means the balance goes below the floor in every consistent order; if only some orders do, the issue is `chronologyUncertain`, which also keeps the posting pending. The floor is zero, or the starting balance when that is already negative, so a fixing entry is never blocked.
4. An unlinked refund without a classification stays a draft (`NeedsReview`). A stored refund or reversal with no usable link is reported as `cashFlowClassificationPending`; it is never counted as income. Refunds may link only to expenses. A reversal must be on the original's account. Refunds and reversals together cannot exceed the original, and must be in its currency.
5. `CashFlowSummary` gained `incomeReversals`, `expenseReversals`, `netIncome` and `netExpense`. Its constructor stays backward compatible. The T009 "pending reversal" behavior now applies only to reversals without a link.
6. Transfers store both amounts as authoritative. `impliedRate` means source-currency units per one destination unit; for 3,500 THB → 100 USD that is 35 THB/USD. A supplied rate is kept as evidence only, must match the currency pair and the transfer date, and is rejected for same-currency transfers.
7. Transfer reversal amounts are measured in the original destination currency. For unlike currencies the returned amount is required. A sale's proceeds transfer cannot be transfer-reversed.
8. An opening is an absolute value at a point in time, and each account has at most one active opening. A movement is ordered against it by `openingOrder`: an earlier local date or known earlier instant is before it; a later date or known later instant is after it; a same-day movement of unknown order must be listed in the opening's coverage (`included` = already in the opening, `excluded` = after it), exactly like an observation. Planners return `beforeOpening` for a movement before the opening unless the opening lists it, a transfer names that account in `confirmRebaseAccounts`, or a correction keeps a placement the operation already had; an unlisted same-day movement returns `unresolvedCoverage`. Movements before the opening still count in balances dated before it. From the opening on they are absorbed (reported in `LedgerReplay.absorbed`) and never counted again. Untracked resolution: if the transfer is before the account's opening, the opening already includes it; with `confirmRebase` the leg is linked and the opening stays unchanged as the anchor, so later corrections cannot leave it stale. With no opening, a confirmed observation after the transfer, or one explicitly including it, covers it.
9. Observations are operation revisions with no stored movement. Replay derives their adjustment. A sale is one transfer-type revision that also carries a valuation observation, with target `pre-sale − removed + gross`. The sale's own movements happen after its observation. `OperationKind.recordSale` was added; `EntryType` is unchanged.
10. After a resolved observation or opening, a balance's fingerprint contributors are that anchor plus later movements. A correction to covered history therefore leaves an anchored balance, and selections confirmed against it, unchanged.
11. Voiding an operation that still has active linked refunds or reversals, or correcting it so they no longer fit (amount, date, type/direction, currency, or a transfer's mirrored endpoints), stays pending as `dependentRecords`. Void the dependents first. A void revision keeps the voided movements for audit.
12. Templates support monthly recurrence only. A day past the end of a shorter month falls on that month's last day. Only income and expense templates are allowed.
13. Posting to an archived account is not blocked in the domain. Archiving only hides the account from `routineEntryAccounts`.
14. Opening coverage may list only this account's non-opening movements, or IDs of commands not yet posted. The correction preview lists movements an opening would newly absorb or release. Account edits through a correction payload are not supported. Openings are created with `planOpening` and corrected or voided through `planRevision`. A second active opening for an account is rejected (`openingExists`); if one exists in stored data, replay reports `conflictingOpening` and the account is unknown until one is voided.
15. A selection named as another's `priorRevisionId` never governs once that superseding revision's effective date has arrived, even on dates the correction is backdated to cover. Before that date the earlier choice still applies, so dated changes keep history intact.
16. When an observation and a movement on the same account both have confirmed instants that contradict their local-date order (for example different time zones), the observation reports `coverageContradiction` instead of placing the movement silently.
17. A representation switch is rechecked against balances at the close of the day before its date, plus the recorded explained adjustment (posted on the switch day into the newly active representation; see 20). Callers compute the reconciliation the same way.
18. Unlabelled date text with a year in the Buddhist Era range (≥ 2400) always needs calendar confirmation, even when only one reading is a real date.
19. **Ownership changes after an opening (FR-003), added 2026-10-11.** The new `domain/ownership.dart` adds `OwnershipAdjustmentPayload` (`OperationKind.adjustOwnership`) and `planOwnershipAdjustment` / `buildOwnershipAdjustmentRevision`.
    - **The adjustment.** It is a dated, confirmed new owned amount. It posts one `MovementRole.adjustment` movement, `EntryType.ownershipAdjustment`, for the difference from the balance at the close of its date. The reason is stored as the note. History is never rescaled.
    - **`recordedBalance`.** The user must confirm the balance they saw as `recordedBalance`; a different ledger balance is `doesNotMatchLedger`. The basis leaves out the operation's own earlier revisions, so a correction is checked against the balance without the adjustment it replaces.
    - **Evidence.** Optional whole-value and share evidence must derive the same owned amount.
    - **Blocking cases.** These block it: an unknown balance (for example before the opening), a future date, an inactive representation, or an unresolved order against the opening.
    - **Corrections and voids.** It can be corrected through `planRevision` (new `_Family.ownership`) and voided.
    - **Not a fixed target.** A later backdated correction keeps the adjustment's fixed difference; it is not a re-derived target. The correction preview shows the effect.
    - **Stored basis (review follow-up).** The confirmed basis is stored on the revision (`OperationRevision.adjustmentBasis`, columns `basis_minor` / `basis_currency`, required exactly for `ownershipAdjustment` rows). Replay reports `ReviewIssueCode.ownershipBasisChanged` (subjects: adjustment ID, account ID) whenever the closing balance of the date minus the adjustment's own movement differs from that basis. For example, a 200,000 × 40% adjustment to 80,000 on 1 March followed by a backdated 5,000 expense on 1 February gives 75,000 and the issue. The issue does not block the correction that causes it (it appears in the preview's `newIssues`). Correcting the adjustment against the current basis clears it.
20. **A switch's explained adjustment is posted.** This replaces the unposted behaviour behind decision 17. `AggregationRevision.adjustmentOperationId` was added, with `isSwitchAdjustment()`.
    - **Into the new representation.** When the explained adjustment names an account of the newly active representation, the switch command also posts it on the switch date as one `EntryType.reconciliation` revision with a `MovementRole.adjustment` movement. This is not cash flow. Without it, the newly active representation would count less or more than the value the switch reconciled. Before this change, a 110,000 total switched to 60,000 + 40,000 holdings with a +10,000 explanation counted only 100,000.
    - **Into the outgoing representation.** An adjustment that names the outgoing representation only explains the difference. The outgoing representation stops counting from the switch date, so nothing is posted.
    - **Belongs to the switch.** `planRevision` rejects correcting or voiding a posted switch adjustment on its own (`notAllowedForMode`); record a new representation choice instead.
    - **Without a switch.** An adjustment sent when there is no switch (first choice, or the same representation) is rejected rather than silently dropped.
    - **Repair (review follow-up).** `ReviseRepresentationChoicePayload` (`OperationKind.reviseRepresentation`) corrects an effective switch: same group, date and representation, with a new adjustment or none. It records a new `AggregationRevision` with `supersedesRevisionId`. The superseded choice stays in history, is excluded from `effectiveAggregationRevisions` and governs nothing.
      - The reconciliation is evaluated again against the current ledger.
      - In the same command, the posted adjustment is revised as a successor revision of `adjustmentOperationId`. It is voided when the adjustment now names the outgoing representation or is no longer needed, and created when there was none.
      - Only switches can be revised (`notAllowedForMode` otherwise); a superseded or unknown choice is `invalidLink`.
22. **Standalone FX evidence rules (`RecordFxEvidencePayload`, `RetireFxEvidencePayload`).**
    - **What a record is.** Every standalone rate is user-supplied with a stated source. It applies only to its exact `asOf` date: no nearest-date or carried-forward use. A future date stays a draft (`futureDate`). Unsupported currencies, the same currency on both sides, a non-positive rate or an empty source are field errors. The evidence ID is unique across all FX evidence.
    - **Reporting rates.** The rates used for reporting on a date are: user-supplied records (standalone or stored with a transfer) that are not replaced or retired, plus the exact rates implied by active cross-currency transfers on their own dates.
    - **Same-date conflict.** A new standalone rate for a pair and date that differs from any reporting rate for that pair and date is `NeedsReview(conflictingFx, [existing IDs…, new ID])`. Re-entering the same rate when a standalone record already gives it is `rate noChange`. So at most one standalone record per pair and date is in use, and one replacement is always enough to correct it. A transfer's implied rate cannot be overridden on its own date: correct the transfer instead.
    - **Replacement.** `replacesEvidenceId` must name a standalone record (not one stored with a transfer) for the same currency pair that is not already replaced or retired. Each record can be replaced at most once (unique `replaces_id`). The replaced record stays stored for audit and is dropped from reporting. The replacement may carry another date.
    - **Retirement.** `RetireFxEvidencePayload` retires a standalone record without replacement. A reason is required. It is stored in the append-only `fx_evidence_retirements` table, and the record is dropped from reporting but kept for audit. A record already replaced or retired, one stored with a transfer, or an unknown ID is `evidenceId invalidLink`. A retired record cannot then be replaced; record a new one instead.
    - **Ledger commands.** Both are receipted ledger commands that bump the ledger revision, because they change reported totals.
21. **Generic previews.** `previewPlannedChange` takes any admitted plan plus the ledger after it; `previewCorrection` now delegates to it. `CorrectionPreview` gained `selectionChanges` (per account, the `SelectionValue` before and after as of the preview date) and `aggregateBefore` / `aggregateAfter` (recorded wealth and the selected known subtotal). This lets a transfer preview explain a selected-amount change without the UI doing any arithmetic. These are explanations only, never religious conclusions.
23. **Stories 3–4 review support.** Added 2026-10-11.
    - **Transfer fee payer.** A transfer's fee may be paid only by one of its tracked endpoints. Any other account, even an existing one, is `feeAccountId invalidEndpoint`.
    - **Coverage links on observations and sales.** Observation and sale coverage may name only operations that move the observed account (its opening included), or IDs of commands not yet posted. Naming the operation itself, or an active operation of another account, is `coverage invalidLink` (`coverageLinkErrors`). Opening coverage already followed this rule.
    - **Pre-sale balance.** The sale keeps the explicit, user-confirmed `recordedPreSaleBalance` (data model: "explicit pre-sale balance"). The new pure `coveredBalanceAt(context, accountId, effectiveDate, coverage, operationId)` computes the balance that check expects: earlier history plus the same-day movements the coverage places before the sale. It uses the same replay as the check, so the UI can show it for confirmation instead of the close-of-day balance.
      - It returns `CoveredBalance{balance, issues, errors}`.
      - Unresolved coverage returns `unresolvedCoverage` issues, with subjects using the pending operation ID.
      - An unknown balance returns an `unknownBalance` issue.
      - Invalid links return field errors.
      - I chose this over deriving the balance when it is absent, because deriving would silently drop the user's confirmation.

## Known limitations

- Replay recomputes from full history on every call. We have not measured performance against the 10,000-operation baseline (T038).
- The generator does not produce cross-currency ledgers, aggregation groups, multiple same-day observations or coverage revisions. Those paths are covered by unit tests only. Untracked resolutions are exercised but rare (9 admitted across all seeds).
- The generator creates openings directly (fixed dates) rather than through `planOpening`, so opening coverage and opening corrections are covered by unit tests only.
- The 16-file purity check covers source imports only. It does not inspect transitive package code.
