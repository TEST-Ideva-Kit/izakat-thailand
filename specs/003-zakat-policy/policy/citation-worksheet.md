# al-Majmūʿ citation worksheet for `provisional-2026.1`

Generated 2026-12-19 from [provisional-2026.1.md](provisional-2026.1.md). 54 rules, 0 citations recorded.

**How to use**

- Owner decision 2026-12-19: every rule needs an al-Majmūʿ citation (volume and page), with no exception for engineering conventions (PRD §3, constitution §IV).
- Fill "al-Majmūʿ volume", "Page" and "Recorded on" for each rule. State the edition once, below, so page numbers can be found again.
- Settle the open decision in a row before citing it; the passage depends on the position chosen.
- "Works the draft names" lists works the engineering draft mentions by title. None gives a volume and page; they are leads, not citations.
- Entries here are owner-cited and not independently verified. Nothing in this file approves the policy: approval is a new policy version with a new ID, an approval record and approved fixtures. `provisional-2026.1` is never approved in place.
- A rule with no citable passage blocks approval until it is reworded or removed from the policy.

**Edition used:** _to be filled by the owner_

## 1. Nisab benchmark

| Rule | Proposed behaviour (start; full text in the policy) | Works the draft names | Open decision | al-Majmūʿ volume | Page | Recorded on |
|---|---|---|---|---|---|---|
| **NIS-01** Gold benchmark of 85 g fine gold | The nisab is the value of **85 grams of fine (pure) gold**, i.e. 85,000 mg at purity 1. The benchmark is a reference price only. It does not imply the user holds gold. Gold holdings stay outside this … | al-Majmu, Fiqh al-Zakah, Abi Dawud | — | | | |
| **NIS-02** Silver benchmark (open decision) | Not used in `provisional-2026.1`. The domain model must accept a benchmark metal and a nisab mass so that a reviewer can choose silver without a schema change. The commonly cited silver nisab is 595 … | Abi Dawud | D-POL-01 | | | |
| **NIS-03** Weight and purity conversion of a quoted price | A benchmark price record holds: price in THB minor units, the quoted unit mass in milligrams, the quoted purity as an exact ratio, the effective date, the source, and whether the user entered it. The … | none | — | | | |
| **NIS-04** Price source | In the prototype, benchmark prices are **user-entered, dated, and source-labelled**, or come from synthetic fixtures. No network feed is used. Each entry records `source` (free text) and … | none | D-POL-02 | | | |
| **NIS-05** Valuation frequency and evaluation points | The threshold is evaluated only at **evaluation points**. These are dates on or before the as-of date that carry: any confirmed ledger event touching an account with a non-excluded selection; any … | none | D-POL-03 | | | |
| **NIS-06** Threshold rounding and comparison | `T(p) = ceil(T_exact)` in THB minor units. The selected base meets nisab when `B(p) ≥ T(p)`. For an integer base this is the same as `B(p) ≥ T_exact`, so the displayed threshold and the comparison … | none | — | | | |

## 2. Ownership and scope

| Rule | Proposed behaviour (start; full text in the policy) | Works the draft names | Open decision | al-Majmūʿ volume | Page | Recorded on |
|---|---|---|---|---|---|---|
| **OWN-01** Only the user's owned amount counts | Contributions come from the ledger's canonical **owned** balance (FR-01). The policy never applies an ownership percentage. Supported account types are cash, bank, fiat e-wallet, and investment. … | none | — | | | |
| **OWN-02** Joint accounts and ownership-share changes | For joint accounts, only the dated owned amount participates. If an owned-share reduction is recorded as an **actual change of ownership** (for example, a gift of part of the share), it is an … | none | — | | | |
| **OWN-03** Bank deposits | Current, savings, and fixed-term deposits in the user's name are owned money and contribute according to the user's selection. Restricted or fixed-term status does not change inclusion automatically … | none | — | | | |
| **OWN-04** Fiat e-wallet balances | Spendable fiat stored-value balances are treated like cash/bank money owned by the user. Points, vouchers, and non-fiat credits are unsupported and outside this assessment. | none | — | | | |
| **OWN-05** Restricted access or disputed ownership | A flagged account keeps its ledger value. Any status or amount whose outcome depends on that account's contribution is `needsReview` with reason `restrictedOrDisputed`. | none | — | | | |
| **OWN-06** Cash | Recorded physical cash is owned money. Ledger completeness is the user's responsibility. A reconciliation adjustment only establishes a balance at its date (FR-03). | none | — | | | |
| **OWN-07** Negative owned balances (added 2026-10-17) | A negative owned balance of an account selected in full contributes **nothing** to the known subtotal (it is clamped to zero), and the base is unknown with reason `negativeBalance`. A negative … | none | — | | | |
| **SCO-01** Selection modes | Full uses the owned balance. Specified uses the dated specified amount while it is fresh. Changed 2026-10-17: a specified amount must not exceed the owned balance at its effective date. An input with … | none | — | | | |
| **SCO-02** An inclusion change is not a religious event | A change in selection takes effect from its effective date only. If, on a date, the selected base crosses the threshold **only** because of a selection change (test in EVAL step 5), the result is … | none | — | | | |
| **SCO-03** A current selection does not prove past eligibility | Selections are never applied before their effective date. Missing selection history before an evaluation point makes that point's base unknown. | none | — | | | |

## 3. Declared investments

| Rule | Proposed behaviour (start; full text in the policy) | Works the draft names | Open decision | al-Majmūʿ volume | Page | Recorded on |
|---|---|---|---|---|---|---|
| **INV-01** Planning-estimate boundary | Investment account values are **user-declared** monetary values (FR-01). The policy does not look through funds, screen for Shariah compliance, or select a profit-only, cost, or market-value method. … | none | — | | | |
| **INV-02** Investment-sensitive outcomes need review | A threshold status (meets/below, start, interruption) is **investment-sensitive** if recomputing it with every investment contribution set to zero changes it. Investment-sensitive statuses are … | none | D-POL-04 | | | |
| **INV-03** No new investment features | This policy consumes only the investment data that 002 already records: owned value, valuation adjustments, transfers, and selections. It adds no units, lots, cost basis, tickers, or prices. | none | — | | | |

## 4. Hawl

| Rule | Proposed behaviour (start; full text in the policy) | Works the draft names | Open decision | al-Majmūʿ volume | Page | Recorded on |
|---|---|---|---|---|---|---|
| **HWL-01** Start of hawl | A hawl starts on the first evaluation point `p` at which the selected base meets nisab, provided that (a) the immediately preceding evaluation point is a **known below-nisab** point, and (b) the … | none | — | | | |
| **HWL-02** Unknown start | If the first evaluation point in the history already meets nisab, or a crossing is caused by an opening value of an account added during tracking, the start is **unknown**. The result is … | none | — | | | |
| **HWL-03** Continuity throughout the hawl | The selected base must meet nisab at **every** evaluation point from the start through the anniversary (inclusive). At each point the check uses the closing base. Where same-day date-only movements … | Minhaj, islamqa | — | | | |
| **HWL-04** Interruption and restart | If the closing base falls below the threshold at a point, and the fall is caused by supported **ownership-reducing** events, the hawl is **interrupted** on that date. Changed 2026-10-17: the same … | none | — | | | |
| **HWL-05** Correction versus actual change | A **correction** (an 002 revision of an earlier record) replaces history. The policy re-evaluates all affected points as if the corrected record had always applied. It keeps the prior evaluation in … | none | — | | | |
| **HWL-06** Unsupported transitions need review | A crossing in either direction caused by any of the following is `needsReview` with the listed reason. The hawl is neither started nor interrupted: - a selection change: `scopeChangeOnly` - a … | none | — | | | |
| **HWL-07** Anniversary date | The anniversary of a hawl starting on Hijri date `(y, m, d)` is `(y+1, m, min(d, monthLength(y+1, m)))` under CAL-01. Only month 12 can lose a day: 30 Dhu al-Hijjah in a leap year becomes 29 Dhu … | none | — | | | |
| **HWL-08** Completion, assessment, and the next hawl | The hawl completes at the **close of the anniversary date**. Continuity (HWL-03) must hold at the anniversary point, including that day's events. If it does, an assessment is produced with the … | none | D-POL-10 | | | |
| **HWL-09** User-asserted start dates | A user may assert a start date with a source and reason; a blank source or reason is rejected. The evaluator then treats that date as the start with evidence `userAttested`, never … | none | D-POL-05 | | | |

## 5. New receipts

| Rule | Proposed behaviour (start; full text in the policy) | Works the draft names | Open decision | al-Majmūʿ volume | Page | Recorded on |
|---|---|---|---|---|---|---|
| **RCP-01** Salary, gifts, and other receipts (proposed: single hawl with itemisation) | Receipts into included accounts during a running hawl **join the current hawl**. At the anniversary, the estimate uses the whole closing selected base. The explanation itemises the receipts received … | aliftaa | D-POL-06 | | | |
| **RCP-02** Alternative: per-receipt hawl | Not used in `provisional-2026.1`. Under this alternative, each receipt that is not growth of existing wealth gets its own hawl from its receipt date, provided the total holding meets nisab. It is due … | al-Majmu | — | | | |

## 6. Mixed funds and transfers

| Rule | Proposed behaviour (start; full text in the policy) | Works the draft names | Open decision | al-Majmūʿ volume | Page | Recorded on |
|---|---|---|---|---|---|---|
| **MIX-01** Withdrawals from mixed funds | Under RCP-01, money is fungible within the selected base. A withdrawal or expense reduces the base and is assessed only through HWL-03/HWL-04. No attribution to particular receipts is made. | none | — | | | |
| **MIX-02** Transfers between cash and investment holdings | A linked transfer between two owned accounts never starts, restarts, or interrupts a hawl by itself, and is never income (FR-02). If both sides have the same inclusion, the base is unchanged. If the … | none | — | | | |
| **MIX-03** Transfers involving untracked owned accounts | The money remains owned, so the transfer is not spending. If it causes a crossing, the result is `needsReview` with reason `incompleteTransfer` until the untracked side is linked. | none | — | | | |

## 7. Threshold changes from prices and FX

| Rule | Proposed behaviour (start; full text in the policy) | Works the draft names | Open decision | al-Majmūʿ volume | Page | Recorded on |
|---|---|---|---|---|---|---|
| **THR-01** Benchmark-only crossing | If the base meets or falls below nisab **only** because the benchmark price changed between points (EVAL step 5), the result is `needsReview` with reason `benchmarkOnlyCrossing`. The hawl is not … | none | D-POL-07 | | | |
| **THR-02** Exchange-rate-only crossing | If a crossing is caused only by a change in an FX rate applied to a foreign-currency contribution, it is treated like THR-01, with reason `fxOnlyCrossing`. | none | — | | | |
| **FXR-01** Conversion of foreign-currency contributions | Each non-THB contribution is converted to THB with a user-supplied, dated, positive rational rate whose as-of date **equals** the evaluation point (validity window `W_fx = 0`, matching 002 … | none | — | | | |
| **FXR-02** Missing rate | A missing rate makes that contribution unknown. The result is `needsReview` with reason `missingFxRate`. The THB known subtotal and the per-currency amounts are shown. A recent rate is never … | none | — | | | |

## 8. Debts, deductions, payments, liabilities

| Rule | Proposed behaviour (start; full text in the policy) | Works the draft names | Open decision | al-Majmūʿ volume | Page | Recorded on |
|---|---|---|---|---|---|---|
| **DEB-01** Debts are not subtracted automatically | Unpaid debts, instalments, and money earmarked for future needs are **never** subtracted from the base. The prototype records no debt input. | Minhaj | D-POL-09 | | | |
| **DEB-02** Policy-approved deductions | `provisional-2026.1` defines **no** deductions. The formula's "after any policy-approved adjustments" term is empty. Actual spending is already reflected in balances and is never deducted twice … | none | — | | | |
| **DEB-03** Advance payments (ta'jil) | Payments are user declarations (PRD §4E). A payment dated before an anniversary is recorded as an **unallocated payment**. It is not credited automatically against a future assessment, and allocation … | none | — | | | |
| **DEB-04** Previous liabilities persist | A saved assessment with result `dueProvisional` remains outstanding until payments are allocated to it by the user. Later spending, a later fall below nisab, a selection change, or a later correction … | none | — | | | |
| **DEB-05** Unpaid prior zakat and the next base | An unpaid prior assessment is **not** subtracted from the next hawl's base. Both are shown. | none | — | | | |

## 9. Calendar and dates

| Rule | Proposed behaviour (start; full text in the policy) | Works the draft names | Open decision | al-Majmūʿ volume | Page | Recorded on |
|---|---|---|---|---|---|---|
| **CAL-01** Tabular (arithmetic) Islamic calendar | Hijri dates are computed with the **tabular Islamic calendar**. It uses the civil (Friday) epoch: 1 Muharram 1 AH = Julian 16 July 622 = proleptic Gregorian 19 July 622 = **JDN 1948440**. Leap years … | none | D-POL-08 | | | |
| **CAL-02** Date boundary | The Hijri date of an event is the Hijri date whose daytime coincides with the event's **Gregorian civil date in the time zone captured with the event** (002 `EffectiveDate`). For "today", the … | none | — | | | |
| **CAL-03** Display and preservation | Every date is shown and stored with its Gregorian civil date, its Hijri date, and the convention ID `tabular-civil-2026.1`. Saved assessments keep the convention they were computed under (FR-05). | none | — | | | |
| **CAL-04** Ambiguous and Buddhist Era dates | These are resolved in the ledger before policy evaluation (002 FR-020). The policy only consumes confirmed canonical Gregorian dates. | none | — | | | |
| **CAL-05** No Gregorian-year or fixed-day hawl | The implementation must not compute an anniversary as "+1 Gregorian year" or "+354/355 days". Fixture FX-12 includes a negative check. | none | — | | | |
| **CHR-01** Same-day date-only ordering | For an evaluation point with date-only movements of unknown relative order, the worst-case minimum is `B_min = base at the start of the day + sum of that day's selected-base decreases`, i.e. all … | none | — | | | |

## 10. Precision, rounding, rate

| Rule | Proposed behaviour (start; full text in the policy) | Works the draft names | Open decision | al-Majmūʿ volume | Page | Recorded on |
|---|---|---|---|---|---|---|
| **PRC-01** Integer minor units | All amounts are integer THB minor units. Intermediates are exact rationals with arbitrary-precision integers (`BigInt`, `Ratio` from `core/money`). No binary floating point is used. | none | — | | | |
| **PRC-02** Where rounding happens | Rounding happens in exactly three places: 1. FX conversion, once per contribution, half-up (FXR-01). 2. Threshold, ceiling (NIS-06). 3. Zakat amount, once per assessment, half-up, applied to the … | none | — | | | |
| **PRC-03** 2.5% lunar-year baseline and its base | `zakatMinor = roundHalfUp(B(A) × 1/40)`. `B(A)` is the closing selected base on the anniversary date, after the (empty) policy-approved adjustments of DEB-02. The rate is the exact ratio 1/40 for a … | Abi Dawud | — | | | |

## 11. Results and reproducibility

| Rule | Proposed behaviour (start; full text in the policy) | Works the draft names | Open decision | al-Majmūʿ volume | Page | Recorded on |
|---|---|---|---|---|---|---|
| **RES-01** Result vocabulary | The fixtures use these status values: / Value / Meaning / PRD FR-04 equivalent / /---/---/---/ / `belowNisab` / The base is known below nisab at the as-of date. Interruptions are listed. / Tracking: … | none | — | | | |
| **RES-02** Labels | Every numerical result carries "Based on the assets and amounts you selected", the policy ID, `UNAPPROVED`, and "provisional, not a certified obligation". Excluded, undecided, and stale items stay … | none | — | | | |
| **RES-03** Snapshots and revisions | An assessment snapshot stores: - the policy ID and calendar convention ID - the as-of and anniversary dates (Gregorian and Hijri) - the per-account contributions and selections - the FX rates and … | none | — | | | |
