# Provisional calculation policy `provisional-2026.1`

| Field | Value |
|---|---|
| Policy ID | `provisional-2026.1` |
| Status | **UNAPPROVED** (engineering proposal for review) |
| Jurisprudence target | Shafi'i (single profile; PRD §2 excludes multiple profiles) |
| Qualified reviewer | none |
| Approval date | none |
| Approved fixtures | none. [fixtures.md](fixtures.md) and [fixtures.json](fixtures.json) are proposed, synthetic, and unapproved. |
| Drafted | 2026-10-17, for feature [003-zakat-policy](../spec.md) |
| Source requirements | [PRD v1.1](../../PRD.md) §3, §4E, FR-04, FR-04A, FR-05, FR-06, §8, §9 |
| PRD dependency | Written against PRD v1.1, working-tree sha256 `e169c28e36faefa685fa55f0ed4b0596a27878a0785875e940bfa12336ece82d` (uncommitted as of 2026-10-17). The committed `specs/PRD.md` is an earlier version. |
| Supersedes | nothing. This is the first policy draft. |
| Revisions | 2026-10-17, after an independent engineering review of the domain: HWL-03, HWL-04, HWL-09, SCO-01, FXR-02, NIS-06, CHR-01, RES-01, and EVAL steps 1, 2 and 6 were clarified or changed, and OWN-07 was added. Each change is marked "Changed 2026-10-17". All remain OPEN. The policy is still a single unapproved draft, so it was revised in place. |

> **No result computed under this policy may be shown, exported, or described as a certified Zakat obligation.** Every output is a provisional planning result. It must carry the policy ID, the status `UNAPPROVED`, and the label "Based on the assets and amounts you selected." This document is not a religious ruling. Engineering acceptance of this document or its fixtures is not religious approval (constitution IV). Every rule below has the status **OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3)** until a named reviewer approves a later version.

## How to read this document

Each rule entry has:

- **Rule ID:** stable identifier, cited by fixtures and code. IDs are never reused. A changed rule in a later policy version keeps its ID and records the change.
- **Proposed behaviour:** what the prototype domain computes under this version.
- **Alternatives:** other positions or designs the reviewer may select instead. Listing an alternative does not reject it.
- **References:** PRD links, or well-known works named by title. "Reference needed" means the engineering author could not cite a precise passage. The reviewer must supply one. No URL in this document was invented. The only URLs are those already in the PRD.
- **Status:** always `OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3)` in this version.

Terms: the **selected base** is the sum of contributions chosen under FR-01 (full, specified, excluded, undecided). The **threshold** is the nisab expressed in THB minor units on a date. An **evaluation point** is a date at which the policy compares the selected base with the threshold (NIS-05). **Minor units** are integer satang (THB has 2 decimal places).

The PRD §3 checklist maps to rules as follows:

| PRD §3 item | Rules |
|---|---|
| Nisab benchmark, weight, purity, price source, valuation frequency | NIS-01 to NIS-06 |
| Eligible ownership, joint shares, deposits, wallet balances | OWN-01 to OWN-07, SCO-01 to SCO-03 |
| Declared investment boundary | INV-01 to INV-03 |
| Hawl beginning and interruption, ownership/inclusion changes, correction vs ownership change, unsupported transitions | HWL-01 to HWL-09, SCO-02 |
| Newly acquired salary, gifts, other receipts | RCP-01, RCP-02 |
| Withdrawals from mixed funds, cash/investment transfers | MIX-01 to MIX-03 |
| Threshold changes from benchmark prices or exchange rates | THR-01, THR-02, FXR-01, FXR-02 |
| Debts, deductions, advance payments, previous liabilities | DEB-01 to DEB-05 |
| Hijri convention and date-boundary rules | CAL-01 to CAL-05, CHR-01 |
| Precision, rounding, 2.5% lunar-year baseline and its base | PRC-01 to PRC-03 |
| Result labels and reproducibility (PRD §3 release policy, FR-04, FR-04A) | RES-01 to RES-03, EVAL |

---

## 1. Nisab benchmark

### NIS-01 — Gold benchmark of 85 g fine gold

- **Proposed behaviour:** The nisab is the value of **85 grams of fine (pure) gold**, i.e. 85,000 mg at purity 1. The benchmark is a reference price only. It does not imply the user holds gold. Gold holdings stay outside this assessment (PRD §2).
- **Alternatives:** (a) 87.48 g, a weight some sources derive from 20 mithqal at a different gram value. (b) 20 mithqal at the purity of a historical dinar (about 22 carat) rather than fine gold. (c) Silver benchmark, see NIS-02. (d) The lower of the gold and silver values.
- **References:** The hadith of 'Ali on 20 dinars and 200 dirhams, Sunan Abi Dawud, Book of Zakat (commonly numbered 1573; the numbering depends on the edition and must be verified). Yusuf al-Qaradawi, *Fiqh al-Zakah*, nisab of money (adopts 85 g; reference needed for the exact chapter and page). Imam al-Nawawi, *al-Majmu' Sharh al-Muhadhdhab*, Kitab al-Zakat (reference needed for the passage on 20 mithqal).
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### NIS-02 — Silver benchmark (open decision)

- **Proposed behaviour:** Not used in `provisional-2026.1`. The domain model must accept a benchmark metal and a nisab mass so that a reviewer can choose silver without a schema change. The commonly cited silver nisab is 595 g fine silver (200 dirhams × 2.975 g).
- **Alternatives:** (a) Silver 595 g as the sole benchmark. A lower threshold makes more users liable, and some contemporary bodies prefer it as more beneficial to recipients. (b) The lower of gold and silver on each date. (c) Gold only (proposed).
- **References:** Sunan Abi Dawud, Book of Zakat, the hadith of 'Ali (200 dirhams; numbering to be verified). Reference needed for the 2.975 g dirham conversion.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3). **Open decision D-POL-01.**

### NIS-03 — Weight and purity conversion of a quoted price

- **Proposed behaviour:** A benchmark price record holds: price in THB minor units, the quoted unit mass in milligrams, the quoted purity as an exact ratio, the effective date, the source, and whether the user entered it. The exact threshold is:

  `T_exact = nisabMassMg × priceMinor / (unitMassMg × purity)` (an exact rational number)

  Examples. A per-gram fine quote: `unitMassMg = 1000`, `purity = 1/1`. Thai bullion quote: one baht-weight of 96.5% gold bar, `unitMassMg = 15244`, `purity = 965/1000`. The bar baht-weight is 15.244 g. The ornament baht-weight is about 15.16 g; it is not used, and an ornament quote must not be entered as a bar quote. Under this rule, the Thai bar factor is `85 / (15.244 × 0.965) ≈ 5.7782` baht-weights. The PRD's illustrative "5.66 × quoted price" is **not adopted**. It gives a different value; see fixture FX-13.
- **Alternatives:** Use 99.99% bullion quotes as the "fine" reference. Treat 96.5% as the benchmark purity directly, i.e. 85 g of 96.5% gold, which gives a lower threshold. A reviewer may also fix a different mass/purity convention.
- **References:** PRD FR-06 (quote unit and purity must match the reviewed convention). The Gold Traders Association of Thailand publishes daily 96.5% quotes (reference needed for the official publication, its unit definition, and licensing).
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### NIS-04 — Price source

- **Proposed behaviour:** In the prototype, benchmark prices are **user-entered, dated, and source-labelled**, or come from synthetic fixtures. No network feed is used. Each entry records `source` (free text) and `userSupplied = true`. Prices are never inferred, interpolated, or defaulted to zero.
- **Alternatives:** A licensed public feed distributed as public reference data (constitution II allows Supabase for public data). Gold Traders Association daily quotes. LBMA-based international prices converted with a dated FX rate.
- **References:** PRD FR-06 (provider, licensing, and historical coverage must be resolved before production approval); PRD §9 decision table "Valuation providers".
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3) and a product/provider decision. **Open decision D-POL-02.**

### NIS-05 — Valuation frequency and evaluation points

- **Proposed behaviour:** The threshold is evaluated only at **evaluation points**. These are dates on or before the as-of date that carry: any confirmed ledger event touching an account with a non-excluded selection; any selection change; any benchmark price; any computed anniversary; and the as-of date itself. At each point, the applicable price is the most recent benchmark whose effective date is on or before the point and **at most 30 days older** than it (the validity window `W_price = 30`). If no price qualifies, the threshold is unknown and the result is `needsReview` with reason `missingBenchmark`. Price movements between recorded prices are not observed. The explanation must list the benchmark dates used and state that unobserved movements were not assessed.
- **Alternatives:** (a) A price applies only on its own date, matching the ledger's FX convention in 002 data-model. Every evaluation point then needs a same-day price. (b) A daily licensed feed, with every calendar day as an evaluation point. (c) Evaluate only at the hawl start and anniversary (not consistent with HWL-03 continuity). (d) A different window length.
- **References:** PRD FR-04 ("compare with the dated applicable nisab, not a permanently frozen threshold"; "do not invent a daily-reset rule"); constitution III ("never synthesize ... continuous evidence"). Reference needed for any juristic basis on valuation frequency.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3). **Open decision D-POL-03** (window length and sampling).

### NIS-06 — Threshold rounding and comparison

- **Proposed behaviour:** `T(p) = ceil(T_exact)` in THB minor units. The selected base meets nisab when `B(p) ≥ T(p)`. For an integer base this is the same as `B(p) ≥ T_exact`, so the displayed threshold and the comparison never disagree. Exactly equal meets nisab. Changed 2026-10-17: a threshold beyond the 64-bit minor-unit range is an arithmetic failure of the evaluation. It is never reported as `missingBenchmark`.
- **Alternatives:** Strictly greater than. Half-up display combined with exact rational comparison, which can show "equal" amounts as below nisab (see FX-13).
- **References:** Reference needed (reaching a complete nisab).
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

## 2. Ownership and scope

### OWN-01 — Only the user's owned amount counts

- **Proposed behaviour:** Contributions come from the ledger's canonical **owned** balance (FR-01). The policy never applies an ownership percentage. Supported account types are cash, bank, fiat e-wallet, and investment. Unsupported asset classes are "outside this assessment", never "exempt".
- **Alternatives:** None proposed. A reviewer may restrict which supported types participate.
- **References:** PRD FR-01, §2. Reference needed for complete ownership (milk tamm) as a condition.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### OWN-02 — Joint accounts and ownership-share changes

- **Proposed behaviour:** For joint accounts, only the dated owned amount participates. If an owned-share reduction is recorded as an **actual change of ownership** (for example, a gift of part of the share), it is an ownership-reducing event and may interrupt under HWL-04. If it is recorded as a **correction** of an earlier mistaken share, it is handled under HWL-05.
- **Alternatives:** Treat every share change as `needsReview`.
- **References:** PRD §3 (distinguish correction from ownership change), FR-01. Reference needed for zakat on jointly owned wealth (khulta) in money.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### OWN-03 — Bank deposits

- **Proposed behaviour:** Current, savings, and fixed-term deposits in the user's name are owned money and contribute according to the user's selection. Restricted or fixed-term status does not change inclusion automatically (FR-01). Interest received is not separated or purified automatically (PRD §2 excludes automated purification). If the user flags an account as restricted or disputed, results that depend on it are `needsReview` (OWN-05).
- **Alternatives:** Exclude credited interest from the base by default. Treat fixed-term deposits as inaccessible until maturity.
- **References:** PRD FR-01, §2. Reference needed for deposits as a claim on a solvent debtor (dayn 'ala mali').
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### OWN-04 — Fiat e-wallet balances

- **Proposed behaviour:** Spendable fiat stored-value balances are treated like cash/bank money owned by the user. Points, vouchers, and non-fiat credits are unsupported and outside this assessment.
- **Alternatives:** Treat e-wallet balances as a claim on the issuer and handle them under a separate receivable rule.
- **References:** PRD §2 (spendable fiat e-wallet balances). Reference needed.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### OWN-05 — Restricted access or disputed ownership

- **Proposed behaviour:** A flagged account keeps its ledger value. Any status or amount whose outcome depends on that account's contribution is `needsReview` with reason `restrictedOrDisputed`.
- **Alternatives:** Exclude flagged accounts until resolved.
- **References:** PRD FR-01.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### OWN-06 — Cash

- **Proposed behaviour:** Recorded physical cash is owned money. Ledger completeness is the user's responsibility. A reconciliation adjustment only establishes a balance at its date (FR-03).
- **Alternatives:** None proposed.
- **References:** PRD FR-01, FR-03.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### OWN-07 — Negative owned balances (added 2026-10-17)

- **Proposed behaviour:** A negative owned balance of an account selected in full contributes **nothing** to the known subtotal (it is clamped to zero), and the base is unknown with reason `negativeBalance`. A negative balance usually means missing records or an overdraft, which is a debt. Letting it lower the base would be an automatic debt deduction (DEB-01). An excluded account contributes zero whatever its balance.
- **Alternatives:** (a) Clamp to zero without review. (b) Subtract it, as a reviewed debt rule under DEB-01.
- **References:** PRD §3 release policy ("Do not automatically subtract unpaid debts"), FR-01. Reference needed.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### SCO-01 — Selection modes

- **Proposed behaviour:** Full uses the owned balance. Specified uses the dated specified amount while it is fresh. Changed 2026-10-17: a specified amount must not exceed the owned balance at its effective date. An input with a larger amount, a specified selection without an amount, or an amount on another mode is rejected. If a specified amount is ever above the owned balance at a point, it no longer matches the balance and is treated as stale. Excluded contributes zero and stays visible. Undecided contributes unknown. A stale specified amount contributes unknown. An unknown contribution makes the base unknown, and the result is `needsReview` with reason `undecidedSelection` or `staleSelection`. The known subtotal is shown with that label and is never called the base.
- **Alternatives:** Treat a known subtotal that already meets nisab as sufficient for the threshold status, while still blocking an amount estimate.
- **References:** PRD FR-01, FR-04, §3 release policy.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### SCO-02 — An inclusion change is not a religious event

- **Proposed behaviour:** A change in selection takes effect from its effective date only. If, on a date, the selected base crosses the threshold **only** because of a selection change (test in EVAL step 5), the result is `needsReview` with reason `scopeChangeOnly`. This applies in both directions: no hawl start, no interruption. A selection change never cancels a saved due assessment (DEB-04).
- **Alternatives:** Treat exclusion as the user's declaration that the money is not zakatable and recompute the hawl without it. This needs a reviewed rule.
- **References:** PRD §3 ("an inclusion toggle alone must not establish a religious interruption or cancel an obligation"), constitution IV.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### SCO-03 — A current selection does not prove past eligibility

- **Proposed behaviour:** Selections are never applied before their effective date. Missing selection history before an evaluation point makes that point's base unknown.
- **Alternatives:** None proposed.
- **References:** PRD FR-01.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

## 3. Declared investments

### INV-01 — Planning-estimate boundary

- **Proposed behaviour:** Investment account values are **user-declared** monetary values (FR-01). The policy does not look through funds, screen for Shariah compliance, or select a profit-only, cost, or market-value method. The contribution is exactly the user's FR-01 selection.
- **Alternatives:** Reviewer-defined treatment by investment subtype. This is out of scope for v1 and would need a PRD change.
- **References:** PRD §3 bullet 3, §3 release policy, FR-04A. AGENTS.md scope note: see [spec.md](../spec.md) open decision D-SCOPE-01.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### INV-02 — Investment-sensitive outcomes need review

- **Proposed behaviour:** A threshold status (meets/below, start, interruption) is **investment-sensitive** if recomputing it with every investment contribution set to zero changes it. Investment-sensitive statuses are `needsReview` with reason `declaredInvestment`. An anniversary estimate whose base includes a non-zero investment contribution is `needsReview`, with an illustrative planning amount shown and labelled. It is never `dueProvisional`. A crossing caused only by an investment valuation adjustment is also `declaredInvestment` (EVAL step 5).
- **Alternatives:** (a) Treat declared investment amounts exactly like cash. The user takes responsibility, and the status can be `hawlRunning` or `dueProvisional`. (b) Exclude investments from status decisions entirely and show them as a separate planning line.
- **References:** PRD §3 bullet 3 ("when only a planning estimate can be offered").
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3). **Open decision D-POL-04.**

### INV-03 — No new investment features

- **Proposed behaviour:** This policy consumes only the investment data that 002 already records: owned value, valuation adjustments, transfers, and selections. It adds no units, lots, cost basis, tickers, or prices.
- **Alternatives:** None in scope.
- **References:** PRD §2 exclusions; spec D-SCOPE-01.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

## 4. Hawl

### HWL-01 — Start of hawl

- **Proposed behaviour:** A hawl starts on the first evaluation point `p` at which the selected base meets nisab, provided that (a) the immediately preceding evaluation point is a **known below-nisab** point, and (b) the crossing on `p` is caused by supported ledger events (EVAL step 5). The start date is the Gregorian civil date of `p` together with its Hijri date (CAL-01). Evidence quality is `supportedByRecords`.
- **Alternatives:** Start on the following day. Start only at a reconciled observation.
- **References:** PRD FR-04, Journey B. Reference needed for the start of hawl upon completing nisab.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### HWL-02 — Unknown start

- **Proposed behaviour:** If the first evaluation point in the history already meets nisab, or a crossing is caused by an opening value of an account added during tracking, the start is **unknown**. The result is `needsReview` with reason `startUnknown`. The start is never defaulted to registration, first import, or an opening date. The explanation asks for earlier balances or a dated user assertion (HWL-09).
- **Alternatives:** Propose a provisional start equal to the earliest record, labelled `estimated`, as a suggestion requiring confirmation.
- **References:** PRD Journey B, FR-04, FR-03 ("a historical snapshot alone cannot prove continuous nisab status").
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### HWL-03 — Continuity throughout the hawl

- **Proposed behaviour:** The selected base must meet nisab at **every** evaluation point from the start through the anniversary (inclusive). At each point the check uses the closing base. Where same-day date-only movements have unknown order, the check also uses the worst-case intraday minimum (CHR-01). Changed 2026-10-17: where every movement of the day has a confirmed instant, the check also uses the **intraday minimum** of the known sequence. A dip below nisab during the day is handled under HWL-04 even if the closing base meets nisab (fixture FX-16 variant 1).
- **Alternatives:** Compare only at the start and end of the year. This is not the reported Shafi'i position, but the reviewer must confirm.
- **References:** PRD §3 and the [Shafi'i continuity guidance](https://islamqa.org/shafii/qibla-shafii/33682/zakat-dont-know-if-wealth-is-above-or-below-nisab/) cited there; Imam al-Nawawi, *Minhaj al-Talibin*, Kitab al-Zakat (reference needed for the passage).
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### HWL-04 — Interruption and restart

- **Proposed behaviour:** If the closing base falls below the threshold at a point, and the fall is caused by supported **ownership-reducing** events, the hawl is **interrupted** on that date. Changed 2026-10-17: the same applies to a confirmed intraday dip (HWL-03). The movement that takes the base below nisab must be a supported ownership-reducing event; otherwise the result is `needsReview` with the HWL-06 reason for that movement, or the HWL-06 reasons for a change since the previous point if the base was already below before the day's first movement. If a later receipt on the same day brings the base back to nisab, a new hawl starts on that date (HWL-01), and the point records the interruption. Supported ownership-reducing events are: actual expenses, recorded payments out, and an actual ownership change under OWN-02. The tracking status becomes below nisab. Reaching nisab again later starts a **new** hawl under HWL-01, because an interruption is a known below-nisab point. The previous hawl does not resume.
- **Alternatives:** None proposed. The reviewer confirms whether restart applies in all cases.
- **References:** PRD §3 ("Shafi'i guidance supports restarting the hawl after eligible wealth falls below nisab", citing the guidance linked in HWL-03); PRD FR-04.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### HWL-05 — Correction versus actual change

- **Proposed behaviour:** A **correction** (an 002 revision of an earlier record) replaces history. The policy re-evaluates all affected points as if the corrected record had always applied. It keeps the prior evaluation in revision history and explains the change. Saved assessments are never overwritten (RES-03). An **actual change** (a new dated event) affects only points on or after its date.
- **Alternatives:** None proposed.
- **References:** PRD §3, FR-04 ("historical corrections must recompute affected assessments, retain revision history").
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### HWL-06 — Unsupported transitions need review

- **Proposed behaviour:** A crossing in either direction caused by any of the following is `needsReview` with the listed reason. The hawl is neither started nor interrupted:
  - a selection change: `scopeChangeOnly`
  - a transfer between included and excluded accounts: `scopeChangeOnly`
  - a transfer to or from an untracked owned account: `incompleteTransfer`
  - an investment valuation: `declaredInvestment`
  - a benchmark price change: `benchmarkOnlyCrossing`
  - a downward reconciliation adjustment of unknown timing: `adjustmentTiming`
  - a flagged account: `restrictedOrDisputed`
  - any event type not listed in HWL-01 or HWL-04: `unsupportedTransition`

  `needsReview` is sticky. Later points keep the result `needsReview` until the user resolves the cause (for example by backdating a selection, linking the transfer, or asserting a date) or a reviewed rule exists.
- **Alternatives:** Per-cause rules supplied by the reviewer.
- **References:** PRD §3 ("Unsupported transitions remain needs review"), constitution IV.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### HWL-07 — Anniversary date

- **Proposed behaviour:** The anniversary of a hawl starting on Hijri date `(y, m, d)` is `(y+1, m, min(d, monthLength(y+1, m)))` under CAL-01. Only month 12 can lose a day: 30 Dhu al-Hijjah in a leap year becomes 29 Dhu al-Hijjah in a common year. The Gregorian date is derived from the Hijri date. A hawl is never computed by adding one Gregorian year or a fixed day count (FR-05).
- **Alternatives:** Map a missing day 30 to 1 Muharram of the following year. Use 354/355 days elapsed.
- **References:** PRD FR-05. Reference needed for a completed lunar year (hawl) when the start day does not exist in the following year.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### HWL-08 — Completion, assessment, and the next hawl

- **Proposed behaviour:** The hawl completes at the **close of the anniversary date**. Continuity (HWL-03) must hold at the anniversary point, including that day's events. If it does, an assessment is produced with the closing base of that day (PRC-03). The next hawl starts on the same anniversary date if the closing base meets nisab there. Reaching an anniversary alone does not establish liability: missing inputs or any open review produce `needsReview` (FR-04).
- **Alternatives:** Completion at the start of the anniversary day, so that spending on that day does not affect the completed hawl. The next hawl starting the following day.
- **References:** PRD FR-04, FR-04A, §4E. Reference needed.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3). **Open decision D-POL-10.**

### HWL-09 — User-asserted start dates

- **Proposed behaviour:** A user may assert a start date with a source and reason; a blank source or reason is rejected. The evaluator then treats that date as the start with evidence `userAttested`, never `supportedByRecords`. If recorded history contradicts the assertion (a known below-nisab point on or after the asserted start and before the evaluation), the result is `needsReview` with reason `assertionConflict`, and both are shown. A system-inferred start and a user assertion are stored separately.

  Changed 2026-10-17 (all OPEN):
  - **Use.** The assertion supplies the start only when the first evaluation point meets nisab and the asserted date is on or before it.
  - **Anniversary before the records.** If the anniversary of the asserted start is on or before the first evaluation point, the attested hawl would complete before any record. It is never evaluated back in time: the result is `needsReview` with reason `anniversaryBeforeRecords`, and the asserted start is shown.
  - **Below-nisab points before the assertion.** A below-nisab point dated before the asserted start is not a conflict. The hawl then follows the records (HWL-01, HWL-04). A record-supported start on the asserted date agrees with it, and the evidence is `supportedByRecords`. A record-supported start on another date, or a below-nisab point on or after the asserted date before records start a hawl, is `assertionConflict`.
  - **Records show nisab before the assertion.** If the first point meets nisab and is dated before the asserted start, the result is `needsReview` with `startUnknown` and `assertionConflict`.
- **Alternatives:** Allow only `needsReview` while the start is user-attested.
- **References:** PRD Journey B, FR-04.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3). **Open decision D-POL-05** (whether an attested start may yield `dueProvisional`).

## 5. New receipts

### RCP-01 — Salary, gifts, and other receipts (proposed: single hawl with itemisation)

- **Proposed behaviour:** Receipts into included accounts during a running hawl **join the current hawl**. At the anniversary, the estimate uses the whole closing selected base. The explanation itemises the receipts received during that hawl (date and amount), so that a reviewer or user can apply RCP-02. Salary is not assessed as a separate category (PRD §2). A receipt that causes a first crossing starts the hawl under HWL-01.
- **Alternatives:** RCP-02 (per-receipt hawl) is the alternative.
- **References:** PRD §3 (newly acquired money "requires careful reconciliation before selecting an implementation rule"), [Jordan Iftaa on acquired wealth](https://www.aliftaa.jo/research-fatwas/2951) (cited in the PRD; its content has not been verified by this draft). The single-hawl approach resembles the merging (dam') associated with the Hanafi school. Its use in a Shafi'i profile requires the reviewer's explicit approval, for example as advance payment (ta'jil) for amounts whose own year has not completed.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3). **Open decision D-POL-06.**

### RCP-02 — Alternative: per-receipt hawl

- **Proposed behaviour:** Not used in `provisional-2026.1`. Under this alternative, each receipt that is not growth of existing wealth gets its own hawl from its receipt date, provided the total holding meets nisab. It is due at its own anniversary. Paying early at the main anniversary is advance payment. This needs a spending attribution rule (first-in-first-out, last-in-first-out, or proportional; see MIX-01). Fixture FX-08 shows both outcomes.
- **Alternatives:** RCP-01.
- **References:** Reference needed (Shafi'i treatment of mal mustafad and ta'jil al-zakat; for example Imam al-Nawawi, *al-Majmu'*, Kitab al-Zakat, passage to be supplied).
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

## 6. Mixed funds and transfers

### MIX-01 — Withdrawals from mixed funds

- **Proposed behaviour:** Under RCP-01, money is fungible within the selected base. A withdrawal or expense reduces the base and is assessed only through HWL-03/HWL-04. No attribution to particular receipts is made.
- **Alternatives:** Under RCP-02, attribute spending to receipts first-in-first-out, last-in-first-out, or proportionally. The reviewer must choose.
- **References:** PRD §3 bullet 6. Reference needed.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### MIX-02 — Transfers between cash and investment holdings

- **Proposed behaviour:** A linked transfer between two owned accounts never starts, restarts, or interrupts a hawl by itself, and is never income (FR-02). If both sides have the same inclusion, the base is unchanged. If the sides differ, the base change is treated as `scopeChangeOnly` (SCO-02) when it causes a crossing. Fees are actual expenses (HWL-04).
- **Alternatives:** None proposed.
- **References:** PRD FR-02, Journey D, §10 DCA scenario.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### MIX-03 — Transfers involving untracked owned accounts

- **Proposed behaviour:** The money remains owned, so the transfer is not spending. If it causes a crossing, the result is `needsReview` with reason `incompleteTransfer` until the untracked side is linked.
- **Alternatives:** None proposed.
- **References:** PRD FR-02.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

## 7. Threshold changes from prices and FX

### THR-01 — Benchmark-only crossing

- **Proposed behaviour:** If the base meets or falls below nisab **only** because the benchmark price changed between points (EVAL step 5), the result is `needsReview` with reason `benchmarkOnlyCrossing`. The hawl is not automatically interrupted, continued, or started. The explanation shows both prices and both thresholds.
- **Alternatives:** (a) Treat a price-only fall below nisab exactly like spending: interrupt and restart. (b) Ignore mid-year price movement and compare only at the start and anniversary. (c) Use a reviewer-defined tolerance.
- **References:** PRD FR-04 ("a gold-price-only crossing or interruption must use the approved policy; do not invent a daily-reset rule"), §9 decision table.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3). **Open decision D-POL-07.**

### THR-02 — Exchange-rate-only crossing

- **Proposed behaviour:** If a crossing is caused only by a change in an FX rate applied to a foreign-currency contribution, it is treated like THR-01, with reason `fxOnlyCrossing`.
- **Alternatives:** As in THR-01.
- **References:** PRD §3 bullet 7.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### FXR-01 — Conversion of foreign-currency contributions

- **Proposed behaviour:** Each non-THB contribution is converted to THB with a user-supplied, dated, positive rational rate whose as-of date **equals** the evaluation point (validity window `W_fx = 0`, matching 002 data-model). Each contribution is rounded once, half-up, to THB minor units, and the rounded contributions are summed. A zero contribution needs no rate.
- **Alternatives:** Use the same 30-day window as NIS-05. Use a licensed FX feed.
- **References:** PRD FR-06; [002 data-model](../../002-core-ledger/data-model.md) "Money and dates".
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### FXR-02 — Missing rate

- **Proposed behaviour:** A missing rate makes that contribution unknown. The result is `needsReview` with reason `missingFxRate`. The THB known subtotal and the per-currency amounts are shown. A recent rate is never substituted, and zero is never used. Changed 2026-10-17: several different rates for the same pair and date are not chosen between; the contribution is unknown with reason `conflictingFxRates`.
- **Alternatives:** None proposed.
- **References:** PRD FR-06, §8 ("unavailable historical rates").
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

## 8. Debts, deductions, payments, liabilities

### DEB-01 — Debts are not subtracted automatically

- **Proposed behaviour:** Unpaid debts, instalments, and money earmarked for future needs are **never** subtracted from the base. The prototype records no debt input.
- **Alternatives:** A reviewed deduction for debts due now. The predominant reported Shafi'i position is that debt does not prevent zakat on money, but the reviewer must confirm. A cap rule is another option.
- **References:** PRD §3 release policy ("Do not automatically subtract unpaid debts"), FR-04A; Imam al-Nawawi, *Minhaj al-Talibin*, Kitab al-Zakat, on debt and zakat (reference needed for the passage).
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3). **Open decision D-POL-09** (covers DEB-01 to DEB-05).

### DEB-02 — Policy-approved deductions

- **Proposed behaviour:** `provisional-2026.1` defines **no** deductions. The formula's "after any policy-approved adjustments" term is empty. Actual spending is already reflected in balances and is never deducted twice (FR-02).
- **Alternatives:** Itemised reviewer-approved adjustments, each justified and applied once.
- **References:** PRD FR-04A.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### DEB-03 — Advance payments (ta'jil)

- **Proposed behaviour:** Payments are user declarations (PRD §4E). A payment dated before an anniversary is recorded as an **unallocated payment**. It is not credited automatically against a future assessment, and allocation is `needsReview`. If the same payment is also recorded as an expense, its balance effect counts once (FR-09).
- **Alternatives:** Credit advance payments against the next assessment of the same hawl if made after nisab was reached.
- **References:** PRD FR-09, §4E. Reference needed for the Shafi'i conditions for ta'jil.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### DEB-04 — Previous liabilities persist

- **Proposed behaviour:** A saved assessment with result `dueProvisional` remains outstanding until payments are allocated to it by the user. Later spending, a later fall below nisab, a selection change, or a later correction never erases it. A correction may create a revised assessment that is shown next to the original, with an explanation (RES-03).
- **Alternatives:** None proposed. The reviewer confirms treatment when wealth is lost after the due date.
- **References:** PRD §3 ("Later spending must not silently erase an obligation already assessed as due"), FR-04, §4E.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### DEB-05 — Unpaid prior zakat and the next base

- **Proposed behaviour:** An unpaid prior assessment is **not** subtracted from the next hawl's base. Both are shown.
- **Alternatives:** Subtract outstanding zakat as a debt owed to recipients.
- **References:** Reference needed.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

## 9. Calendar and dates

### CAL-01 — Tabular (arithmetic) Islamic calendar

- **Proposed behaviour:** Hijri dates are computed with the **tabular Islamic calendar**. It uses the civil (Friday) epoch: 1 Muharram 1 AH = Julian 16 July 622 = proleptic Gregorian 19 July 622 = **JDN 1948440**. Leap years follow a 30-year cycle: year `y` is a leap year when `(14 + 11·y) mod 30 < 11`. That is cycle positions 2, 5, 7, 10, 13, 16, 18, 21, 24, 26, 29. Odd months have 30 days and even months 29, except month 12, which has 30 days in a leap year. A common year has 354 days, a leap year 355, and each 30-year cycle 10,631 days. The calendar needs only integer arithmetic and no package (constitution: no new dependencies). All divisions below are floor divisions on non-negative operands.

  ```text
  ISLAMIC_EPOCH_JDN = 1948440

  hijriToJdn(y, m, d) = d + 29·(m−1) + floor(m/2) + 354·(y−1)
                        + floor((3 + 11·y)/30) + ISLAMIC_EPOCH_JDN − 1

  jdnToHijri(J):
    y = floor((30·(J − ISLAMIC_EPOCH_JDN) + 10646) / 10631)
    priorDays = J − hijriToJdn(y, 1, 1)
    m = floor((11·priorDays + 330) / 325)
    d = J − hijriToJdn(y, m, 1) + 1

  gregorianToJdn(Y, M, D):            (Fliegel–Van Flandern)
    a = floor((14 − M)/12); yy = Y + 4800 − a; mm = M + 12·a − 3
    J = D + floor((153·mm + 2)/5) + 365·yy + floor(yy/4) − floor(yy/100) + floor(yy/400) − 32045

  Dart alternative: J = DateTime.utc(Y, M, D).difference(DateTime.utc(1970, 1, 1)).inDays + 2440588
  ```

  Worked check, 2026-06-16:
  1. `a = 0`, `yy = 6826`, `mm = 3`, so `J = 16 + 92 + 2,491,490 + 1706 − 68 + 17 − 32045 = 2,461,208`.
  2. `y = floor((30 × 512,768 + 10,646) / 10,631) = floor(15,393,686 / 10,631) = 1447`.
  3. `hijriToJdn(1447, 1, 1) = 1 + 0 + 0 + 511,884 + 530 + 1,948,439 = 2,460,854`, so `priorDays = 354`.
  4. `m = floor(4224 / 325) = 12`.
  5. `hijriToJdn(1447, 12, 1) = 2,461,179`, so `d = 30`.

  Result: **30 Dhu al-Hijjah 1447**. Year 1447 is a leap year: `(14 + 11·1447) mod 30 = 1`.

  The engineering author round-tripped the formulas for every day from 1900-01-01 to 2199-12-31. The implementation must reject dates outside a declared supported range (proposed: Gregorian 1900-01-01 to 2199-12-31).
- **Alternatives:** (a) Umm al-Qura tables (Saudi), which need bundled tables and differ from the tabular calendar by about 1 day at times. For example, 1 Muharram 1447 is 26 June 2025 in Umm al-Qura but 27 June 2025 in the tabular calendar; verify against the official table. (b) Local crescent sighting as announced by the Office of the Chularatchamontri / Central Islamic Committee of Thailand (reference needed). This cannot be computed in advance and needs dated announcements. (c) Astronomical (Thursday) epoch JDN 1948439. (d) A different leap-year pattern (other tabular variants).
- **References:** E. M. Reingold and N. Dershowitz, *Calendrical Calculations* (Cambridge University Press), chapter "The Islamic Calendar" (arithmetic calendar with this leap rule and epoch). H. F. Fliegel and T. C. Van Flandern, "A Machine Algorithm for Processing Calendar Dates", *Communications of the ACM* 11(10), 1968. PRD FR-05.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3). **Open decision D-POL-08** (calendar convention).

### CAL-02 — Date boundary

- **Proposed behaviour:** The Hijri date of an event is the Hijri date whose daytime coincides with the event's **Gregorian civil date in the time zone captured with the event** (002 `EffectiveDate`). For "today", the device's current time zone is used. Sunset is ignored. An event at 23:30 Asia/Bangkok on 2026-06-16 is 30 Dhu al-Hijjah 1447, not 1 Muharram 1448. Changing the device time zone never re-dates stored events (FR-05).
- **Alternatives:** The Hijri day begins at local sunset. This needs location and a solar algorithm, and date-only entries would then be ambiguous after sunset.
- **References:** PRD FR-05. Reference needed for the juristic day boundary.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### CAL-03 — Display and preservation

- **Proposed behaviour:** Every date is shown and stored with its Gregorian civil date, its Hijri date, and the convention ID `tabular-civil-2026.1`. Saved assessments keep the convention they were computed under (FR-05).
- **Alternatives:** None proposed.
- **References:** PRD FR-05.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### CAL-04 — Ambiguous and Buddhist Era dates

- **Proposed behaviour:** These are resolved in the ledger before policy evaluation (002 FR-020). The policy only consumes confirmed canonical Gregorian dates.
- **Alternatives:** None proposed.
- **References:** PRD FR-05.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### CAL-05 — No Gregorian-year or fixed-day hawl

- **Proposed behaviour:** The implementation must not compute an anniversary as "+1 Gregorian year" or "+354/355 days". Fixture FX-12 includes a negative check.
- **Alternatives:** None proposed.
- **References:** PRD FR-05.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### CHR-01 — Same-day date-only ordering

- **Proposed behaviour:** For an evaluation point with date-only movements of unknown relative order, the worst-case minimum is `B_min = base at the start of the day + sum of that day's selected-base decreases`, i.e. all decreases are applied first. Movements with confirmed instants are applied in time order. Changed 2026-10-17: valuation and reconciliation targets are end-of-day values and are not moved earlier, so `B_min` is the **lowest candidate** of the start-of-day base with all decreasing flows applied and the closing base. Example: start 100, date-only expense 30, reconciliation target 80 gives closing 80 and `B_min = 70`. If a candidate is unknown (for example an account would be negative, OWN-07), `B_min` is unknown and the point needs review with `chronologyUnknown` and that candidate's reasons. If the closing base meets nisab but `B_min` does not, the result is `needsReview` with reason `chronologyUnknown`. If the closing base is below nisab, the base was certainly below on that date, and HWL-04 or HWL-06 applies.
- **Alternatives:** Ask for order only when the user opens the review.
- **References:** PRD FR-05, §10 date-only scenario.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

## 10. Precision, rounding, rate

### PRC-01 — Integer minor units

- **Proposed behaviour:** All amounts are integer THB minor units. Intermediates are exact rationals with arbitrary-precision integers (`BigInt`, `Ratio` from `core/money`). No binary floating point is used.
- **Alternatives:** None proposed.
- **References:** Constitution III; 002 data-model.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### PRC-02 — Where rounding happens

- **Proposed behaviour:** Rounding happens in exactly three places:
  1. FX conversion, once per contribution, half-up (FXR-01).
  2. Threshold, ceiling (NIS-06).
  3. Zakat amount, once per assessment, half-up, applied to the total selected base after conversion. Per-account amounts are never rounded and summed.

  Every result records whether rounding occurred.
- **Alternatives:** Round the zakat amount up (ceiling) as a precaution. Round to whole baht.
- **References:** Reference needed.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### PRC-03 — 2.5% lunar-year baseline and its base

- **Proposed behaviour:** `zakatMinor = roundHalfUp(B(A) × 1/40)`. `B(A)` is the closing selected base on the anniversary date, after the (empty) policy-approved adjustments of DEB-02. The rate is the exact ratio 1/40 for a lunar (Hijri) year. Under `provisional-2026.1` the amount is labelled a provisional estimate.
- **Alternatives:** About 2.577% when a Gregorian year is used. This is rejected because the hawl is Hijri (CAL-01).
- **References:** Sunan Abi Dawud, Book of Zakat, the hadith of 'Ali (5 dirhams on 200; numbering to be verified); PRD FR-04A.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

## 11. Results and reproducibility

### RES-01 — Result vocabulary

- **Proposed behaviour:** The fixtures use these status values:

  | Value | Meaning | PRD FR-04 equivalent |
  |---|---|---|
  | `belowNisab` | The base is known below nisab at the as-of date. Interruptions are listed. | Tracking: below nisab or interrupted. Assessment: not due under the selected policy. |
  | `hawlRunning` | A hawl started on a known or attested date and the anniversary is in the future. | Tracking: tracking hawl. |
  | `dueProvisional` | The as-of date is an anniversary with complete inputs and continuity, and an amount was computed. | Assessment: due (provisional). |
  | `needsReview` | One or more reasons apply. Any amount shown is illustrative. | Assessment: needs review. |

  Evidence quality is reported separately as `supportedByRecords`, `userAttested`, `estimated`, or `incomplete`. Reason codes:
  - `startUnknown`
  - `missingBenchmark`
  - `missingFxRate`
  - `undecidedSelection`
  - `staleSelection`
  - `scopeChangeOnly`
  - `incompleteTransfer`
  - `declaredInvestment`
  - `benchmarkOnlyCrossing`
  - `fxOnlyCrossing`
  - `adjustmentTiming`
  - `restrictedOrDisputed`
  - `chronologyUnknown`
  - `assertionConflict`
  - `unsupportedTransition`
  - `negativeBalance` (added 2026-10-17, OWN-07)
  - `anniversaryBeforeRecords` (added 2026-10-17, HWL-09)
  - `conflictingFxRates` (added 2026-10-17, FXR-02)
- **Alternatives:** None proposed.
- **References:** PRD FR-04.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### RES-02 — Labels

- **Proposed behaviour:** Every numerical result carries "Based on the assets and amounts you selected", the policy ID, `UNAPPROVED`, and "provisional, not a certified obligation". Excluded, undecided, and stale items stay visible.
- **Alternatives:** None proposed.
- **References:** PRD §1, FR-04, §3 release policy.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

### RES-03 — Snapshots and revisions

- **Proposed behaviour:** An assessment snapshot stores:
  - the policy ID and calendar convention ID
  - the as-of and anniversary dates (Gregorian and Hijri)
  - the per-account contributions and selections
  - the FX rates and benchmark records used, with sources
  - the threshold and the base
  - the formula and amount, and whether rounding occurred
  - the evidence quality, the reasons, and the explanation

  A later policy version or correction creates a new snapshot linked to the old one and never edits it.
- **Alternatives:** None proposed.
- **References:** PRD FR-04A, FR-06, §3 release policy.
- **Status:** OPEN — requires owner-recorded al-Majmūʿ citation (PRD §3).

## EVAL — Normative evaluation procedure (deterministic)

Inputs:
- the as-of date `E`
- accounts (type, currency, flags)
- confirmed ledger events (date, time precision, time zone, kind, amounts)
- dated selections
- benchmark price records
- FX records
- optional start assertions
- saved assessments and payments

Procedure:

1. **Points:** Collect the evaluation points `P ≤ E` (NIS-05). Add each anniversary computed in step 6 as soon as it is known, while it is `≤ E`. Points are evaluated once each, in strictly increasing date order; an anniversary is never on or before a point already evaluated (changed 2026-10-17).
2. **Base:** For each `p`, compute the closing selected base `B(p)` (SCO-01, OWN-*, FXR-01). For date-only same-day movements, also compute `B_min(p)` (CHR-01). Where every movement of the day has a confirmed instant, also keep the intraday sequence (HWL-03, changed 2026-10-17). An unknown contribution makes `B(p)` unknown, which gives `needsReview` with the matching reason.
3. **Threshold:** Compute `T(p)` from the applicable benchmark (NIS-03, NIS-05, NIS-06). If no benchmark applies, the result is `needsReview` with reason `missingBenchmark`.
4. **Classify:** `p` meets nisab when `B(p) ≥ T(p)` and (where relevant) `B_min(p) ≥ T(p)`.
5. **Cause test:** When the classification changes between consecutive points `q → p`, recompute `p` with three things held at their values from `q`: the selection, every investment valuation, and the benchmark price (and FX rate). Apply only the supported ledger events on `p`:
   - income, refunds, and receipts (increase)
   - expenses, payments, and actual ownership reductions (decrease)
   - linked transfers between accounts with the same inclusion

   If the change still occurs, it is **supported** (HWL-01 or HWL-04). Otherwise it is attributed to the unsupported causes present on `p` (HWL-06, THR-01, THR-02, SCO-02, INV-02, MIX-03). Investment sensitivity (INV-02) is checked at every status decision.
6. **State machine:** States are `unknownPrior`, `below`, `running(start)`, and `review(reasons)`.
   - The first point gives `below` if it does not meet nisab (or `review(assertionConflict)` if it is on or after an asserted start). If it meets nisab, the state becomes `review(startUnknown)`, or `running` if an assertion applies (HWL-09). Changed 2026-10-17: if the anniversary of the asserted start is on or before the first point, the state becomes `review(anniversaryBeforeRecords)` instead; the hawl is never evaluated back in time.
   - `below` to `running` happens on a supported crossing.
   - `running` to `below` happens on a supported drop; record `interruptedOn`. A supported confirmed intraday dip followed by a supported receipt on the same day records `interruptedOn` and starts a new `running(p)` (HWL-04, changed 2026-10-17).
   - Any unsupported crossing gives `review` (sticky).
   - While `running(start)`, compute `A = anniversary(start)` (HWL-07). If `A ≤ E`, evaluate `A`:
     - If continuity holds through `A`, create an assessment at `A` with `zakatMinor` (PRC-03), or `needsReview` per INV-02. Then the next state is `running(A)` if `B(A) ≥ T(A)`, else `below`.
7. **Output at `E`:**
   - `status`:
     - `needsReview` if the state is `review`.
     - Otherwise `dueProvisional` if an assessment was created at `A = E`.
     - Otherwise `hawlRunning` or `belowNisab` from the state.
   - Also output:
     - `hawlStart`, `anniversary`, and `interruptedOn` (each in Gregorian and Hijri)
     - `selectedBaseMinor` and `nisabThresholdMinor` at `E`
     - `zakatMinor`
     - the reasons and the evidence quality
     - `assessments`: every assessment created at or before `E`, with outstanding amounts under DEB-04

## Approval record

| Field | Value |
|---|---|
| Reviewer name and qualification | none |
| Review date | none |
| Rules approved | none |
| Rules changed by reviewer | none |
| Fixtures approved | none |
| Next version | to be issued as a new file, with this file retained unchanged (PRD §3: "Rule updates must retain historical versions") |
