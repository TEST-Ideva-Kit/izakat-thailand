# Proposed worked fixtures for `provisional-2026.1`

**Status:** UNAPPROVED, synthetic data only. Reviewer: none. Approval date: none.
**Machine-readable copy:** [fixtures.json](fixtures.json). That file is canonical for executable tests. This page explains it. If the two disagree, that is a defect to fix, not a choice.
**Policy:** [provisional-2026.1.md](provisional-2026.1.md).

> These fixtures demonstrate the arithmetic and state transitions of an **unapproved** proposal. They are not religious rulings, real prices, or personal obligations. No outcome below may be presented as a certified Zakat obligation. All amounts are THB minor units (satang) unless stated otherwise. Displayed baht values are for reading only.

## Common inputs

- **Benchmark** `fineGram`: 4,000.00 THB per gram of fine gold (`priceMinor 400000`, `unitMassMg 1000`, purity 1/1).
  - Threshold `T = ceil(85,000 × 400,000 / 1,000) = 34,000,000` (340,000.00 THB).
  - At 4,200.00 THB/g the threshold is `35,700,000` (357,000.00 THB).
- **Benchmark** `thaiBar965` (FX-13 only): 58,970.00 THB per 15.244 g bar at 96.5%.
- **Validity window:** benchmarks 30 days; FX same date only (NIS-05, FXR-01).
- **Rate:** 1/40. The zakat amount is `roundHalfUp(base / 40)` per assessment (PRC-02, PRC-03).
- **Time zone:** Asia/Bangkok. Entries are date-only unless stated.
- **Selections:** every account is "full" from its first date unless stated.

## Hijri convention used (CAL-01): how to verify any date

These are the tabular Islamic calendar formulas with the civil epoch `ISLAMIC_EPOCH_JDN = 1948440`. All divisions are floor divisions; the operands are non-negative in the supported range.

```text
gregorianToJdn(Y,M,D): a=(14−M)/12; yy=Y+4800−a; mm=M+12a−3
                       J = D + (153·mm+2)/5 + 365·yy + yy/4 − yy/100 + yy/400 − 32045
hijriToJdn(y,m,d)    = d + 29(m−1) + m/2 + 354(y−1) + (3+11y)/30 + 1948439
jdnToHijri(J):         y = (30(J−1948440) + 10646)/10631
                       priorDays = J − hijriToJdn(y,1,1);  m = (11·priorDays + 330)/325
                       d = J − hijriToJdn(y,m,1) + 1
leap(y) ⇔ (14 + 11y) mod 30 < 11;  month length: odd 30, even 29, month 12 = 30 in a leap year
anniversary(y,m,d) = (y+1, m, min(d, monthLength(y+1, m)))
```

Year starts (1 Muharram) under this convention:
- 1446: 2024-07-08 (common year)
- 1447: 2025-06-27 (leap year: `(14+11·1447) mod 30 = 1`)
- 1448: 2026-06-17 (common year: `= 12`)
- 1449: 2027-06-06

### Date reference table

Every Gregorian/Hijri pair in the fixtures, with the intermediate values. For each row, `y = floor((30·(JDN − 1948440) + 10646)/10631)` gives the column "y". "JDN(y,1,1)" is the year start. `priorDays = JDN − JDN(y,1,1)`, and `m = floor((11·priorDays + 330)/325)`. The Hijri day is `JDN − JDN(y,m,1) + 1`. The engineering author cross-checked all 115 date pairs in `fixtures.json` against an independent implementation of these formulas. The 2026-10-17 domain review added 13 pairs (assessment hawl starts and receipts, and the FX-16 dipping-order variant), giving 128; the host tests convert every pair both ways. The only new Gregorian date, 2026-06-04, has its own row below.

| Gregorian | Weekday | JDN | y | JDN(y,1,1) | priorDays | m | JDN(y,m,1) | Hijri |
|---|---|---|---|---|---|---|---|---|
| 2025-01-05 | Sun | 2460681 | 1446 | 2460500 | 181 | 7 | 2460677 | 1446-07-05 (5 Rajab 1446) |
| 2025-02-01 | Sat | 2460708 | 1446 | 2460500 | 208 | 8 | 2460707 | 1446-08-02 (2 Sha'ban 1446) |
| 2025-05-25 | Sun | 2460821 | 1446 | 2460500 | 321 | 11 | 2460795 | 1446-11-27 (27 Dhu al-Qa'dah 1446) |
| 2025-06-01 | Sun | 2460828 | 1446 | 2460500 | 328 | 12 | 2460825 | 1446-12-04 (4 Dhu al-Hijjah 1446) |
| 2025-06-15 | Sun | 2460842 | 1446 | 2460500 | 342 | 12 | 2460825 | 1446-12-18 (18 Dhu al-Hijjah 1446) |
| 2025-07-01 | Tue | 2460858 | 1447 | 2460854 | 4 | 1 | 2460854 | 1447-01-05 (5 Muharram 1447) |
| 2025-08-01 | Fri | 2460889 | 1447 | 2460854 | 35 | 2 | 2460884 | 1447-02-06 (6 Safar 1447) |
| 2025-09-25 | Thu | 2460944 | 1447 | 2460854 | 90 | 4 | 2460943 | 1447-04-02 (2 Rabi' al-Thani 1447) |
| 2025-11-20 | Thu | 2461000 | 1447 | 2460854 | 146 | 5 | 2460972 | 1447-05-29 (29 Jumada al-Ula 1447) |
| 2025-12-25 | Thu | 2461035 | 1447 | 2460854 | 181 | 7 | 2461031 | 1447-07-05 (5 Rajab 1447) |
| 2026-01-05 | Mon | 2461046 | 1447 | 2460854 | 192 | 7 | 2461031 | 1447-07-16 (16 Rajab 1447) |
| 2026-01-21 | Wed | 2461062 | 1447 | 2460854 | 208 | 8 | 2461061 | 1447-08-02 (2 Sha'ban 1447) |
| 2026-02-01 | Sun | 2461073 | 1447 | 2460854 | 219 | 8 | 2461061 | 1447-08-13 (13 Sha'ban 1447) |
| 2026-02-10 | Tue | 2461082 | 1447 | 2460854 | 228 | 8 | 2461061 | 1447-08-22 (22 Sha'ban 1447) |
| 2026-03-01 | Sun | 2461101 | 1447 | 2460854 | 247 | 9 | 2461090 | 1447-09-12 (12 Ramadan 1447) |
| 2026-03-10 | Tue | 2461110 | 1447 | 2460854 | 256 | 9 | 2461090 | 1447-09-21 (21 Ramadan 1447) |
| 2026-03-15 | Sun | 2461115 | 1447 | 2460854 | 261 | 9 | 2461090 | 1447-09-26 (26 Ramadan 1447) |
| 2026-05-14 | Thu | 2461175 | 1447 | 2460854 | 321 | 11 | 2461149 | 1447-11-27 (27 Dhu al-Qa'dah 1447) |
| 2026-06-01 | Mon | 2461193 | 1447 | 2460854 | 339 | 12 | 2461179 | 1447-12-15 (15 Dhu al-Hijjah 1447) |
| 2026-06-04 | Thu | 2461196 | 1447 | 2460854 | 342 | 12 | 2461179 | 1447-12-18 (18 Dhu al-Hijjah 1447) |
| 2026-06-16 | Tue | 2461208 | 1447 | 2460854 | 354 | 12 | 2461179 | 1447-12-30 (30 Dhu al-Hijjah 1447) |
| 2026-07-22 | Wed | 2461244 | 1448 | 2461209 | 35 | 2 | 2461239 | 1448-02-06 (6 Safar 1448) |
| 2026-09-15 | Tue | 2461299 | 1448 | 2461209 | 90 | 4 | 2461298 | 1448-04-02 (2 Rabi' al-Thani 1448) |
| 2026-11-10 | Tue | 2461355 | 1448 | 2461209 | 146 | 5 | 2461327 | 1448-05-29 (29 Jumada al-Ula 1448) |
| 2026-12-15 | Tue | 2461390 | 1448 | 2461209 | 181 | 7 | 2461386 | 1448-07-05 (5 Rajab 1448) |
| 2027-02-19 | Fri | 2461456 | 1448 | 2461209 | 247 | 9 | 2461445 | 1448-09-12 (12 Ramadan 1448) |
| 2027-02-28 | Sun | 2461465 | 1448 | 2461209 | 256 | 9 | 2461445 | 1448-09-21 (21 Ramadan 1448) |
| 2027-03-05 | Fri | 2461470 | 1448 | 2461209 | 261 | 9 | 2461445 | 1448-09-26 (26 Ramadan 1448) |
| 2027-06-05 | Sat | 2461562 | 1448 | 2461209 | 353 | 12 | 2461534 | 1448-12-29 (29 Dhu al-Hijjah 1448) |
| 2027-06-06 | Sun | 2461563 | 1449 | 2461563 | 0 | 1 | 2461563 | 1449-01-01 (1 Muharram 1449) |
| 2027-06-16 | Wed | 2461573 | 1449 | 2461563 | 10 | 1 | 2461563 | 1449-01-11 (11 Muharram 1449) |

Weekday check: `(JDN + 1) mod 7` gives 0 = Sunday. 1 Muharram 1 AH (JDN 1948440) is a Friday, as the civil epoch requires.

## Fixture index

| ID | Scenario (PRD §8) | As-of | Expected status | Key result |
|---|---|---|---|---|
| FX-01 | Below nisab | 2026-03-01 | `belowNisab` | 30,000,000 < 34,000,000 |
| FX-02 | Exactly at nisab | 2026-03-10 | `hawlRunning` | 34,000,000 = threshold; start 21 Ramadan 1447 |
| FX-03 | Above nisab, complete hawl | 2026-01-21 | `dueProvisional` | 1,000,000 |
| FX-04 | First known crossing | 2026-03-01 | `hawlRunning` | start 12 Ramadan 1447 |
| FX-05 | Uncertain historical crossing | 2026-01-05 | `needsReview` | `startUnknown` |
| FX-06 | Spending that interrupts | 2025-08-01 | `hawlRunning` | interrupted 2025-06-15; new start 2025-08-01 |
| FX-07 | Spending that does not interrupt | 2026-01-21 | `dueProvisional` | 875,001 (half-up from 875,000.5) |
| FX-08 | New salary under proposed rule | 2026-01-21 | `dueProvisional` | 1,225,000 (RCP-01); RCP-02 alternative shown |
| FX-09 | Due, then later spending | 2026-02-10 | `belowNisab` | 1,000,000 outstanding persists |
| FX-10 | Gold-price-only threshold change | 2025-07-01 | `needsReview` | `benchmarkOnlyCrossing` |
| FX-11 | Foreign currency, missing rate | 2026-03-01 | `needsReview` | `missingFxRate` |
| FX-12 | Hijri year boundary | 2027-06-05 | `dueProvisional` | anniversary clamped to 29 Dhu al-Hijjah 1448; 875,001 |
| FX-13 | Thai 96.5% quote conversion (extra) | 2026-03-10 | `hawlRunning` | threshold 34,074,054; one-satang boundary |
| FX-14 | Declared investment crossing (extra) | 2026-03-15 | `needsReview` | `declaredInvestment` |
| FX-15 | Inclusion toggle only (extra) | 2025-06-01 | `needsReview` | `scopeChangeOnly` |
| FX-16 | Same-day date-only order (extra) | 2025-06-15 | `needsReview` | `chronologyUnknown`; instant variants: no dip, or a dip that interrupts and restarts |

FX-01 to FX-12 are the scenarios requested for this feature. FX-13 to FX-16 cover other PRD §3, §8, and §10 requirements that the policy must handle.

---

## FX-01 — Below nisab

Bank opening 2026-03-01 (12 Ramadan 1447): 30,000,000. Benchmark 2026-03-01: 400,000/g.

| Date | Hijri | Base | Threshold | Class |
|---|---|---|---|---|
| 2026-03-01 | 1447-09-12 | 30,000,000 | 34,000,000 | below |

**Expected:** `belowNisab`, evidence `supportedByRecords`. No hawl start, no amount.

## FX-02 — Exactly at nisab

Opening 2026-03-01: 30,000,000. Income 2026-03-10: 4,000,000. Benchmark 2026-03-01 only; on 03-10 it is 9 days old, inside the 30-day window.

| Date | Hijri | Base | Threshold | Class |
|---|---|---|---|---|
| 2026-03-01 | 1447-09-12 | 30,000,000 | 34,000,000 | below |
| 2026-03-10 | 1447-09-21 | 34,000,000 | 34,000,000 | meets → start (supported: income) |

**Expected:** `hawlRunning`. Start 2026-03-10 (21 Ramadan 1447). Anniversary (1448, 9, 21) = **2027-02-28**.
**Variant:** with income 3,999,999 the base is 33,999,999 and the result is `belowNisab` (NIS-06: `≥`, ceiling threshold).

## FX-03 — Above nisab through a complete hawl

Opening 2025-01-05: 20,000,000. Income 2025-02-01: 20,000,000. Benchmarks 2025-01-05, 2025-02-01, 2026-01-21. No other events.

| Date | Hijri | Base | Threshold | Class |
|---|---|---|---|---|
| 2025-01-05 | 1446-07-05 | 20,000,000 | 34,000,000 | below |
| 2025-02-01 | 1446-08-02 | 40,000,000 | 34,000,000 | meets → start |
| 2026-01-21 | 1447-08-02 | 40,000,000 | 34,000,000 | anniversary |

The anniversary is (1446+1, 8, 2) = 2 Sha'ban 1447 = JDN 2461062 = 2026-01-21, which is 354 days after the start. Zakat = 40,000,000 / 40 = **1,000,000** (10,000.00 THB), not rounded.
**Expected:** `dueProvisional`. The assessment is saved and outstanding (1,000,000). The next hawl starts 2026-01-21 (HWL-08).

## FX-04 — First known crossing

Opening 2026-01-05: 25,000,000. Salary 2026-02-01: 5,000,000. Salary 2026-03-01: 5,000,000. Benchmarks on all three dates.

| Date | Hijri | Base | Class |
|---|---|---|---|
| 2026-01-05 | 1447-07-16 | 25,000,000 | below |
| 2026-02-01 | 1447-08-13 | 30,000,000 | below |
| 2026-03-01 | 1447-09-12 | 35,000,000 | meets → start (supported: receipt) |

**Expected:** `hawlRunning`, `supportedByRecords`. The prior point is a known below-nisab point. Start 12 Ramadan 1447, anniversary **2027-02-19** (12 Ramadan 1448).

## FX-05 — Uncertain historical crossing

The first and only record is an opening on 2026-01-05 of 50,000,000, which is above the 34,000,000 threshold.

**Expected:** `needsReview`, reason `startUnknown`, evidence `incomplete`. The start is **not** defaulted to 2026-01-05 (HWL-02). The explanation asks for earlier balances or a dated assertion.
**Variant (HWL-09, open decision D-POL-05):** the user asserts a start of 2025-11-20 (29 Jumada al-Ula 1447) from recollection. The result is `hawlRunning` with evidence `userAttested`, and the anniversary is (1448, 5, 29) = **2026-11-10**. The assertion covers the start condition, so no benchmark is needed for the asserted date. Later records that contradict it give `assertionConflict`.

## FX-06 — Spending that interrupts, then a new hawl

Opening 2025-01-05: 20,000,000. Income 2025-02-01: 20,000,000. Expense 2025-06-15: 7,000,000. Income 2025-08-01: 2,000,000.

| Date | Hijri | Base | Class |
|---|---|---|---|
| 2025-01-05 | 1446-07-05 | 20,000,000 | below |
| 2025-02-01 | 1446-08-02 | 40,000,000 | meets → start |
| 2025-06-15 | 1446-12-18 | 33,000,000 | below → **interrupted** (supported: expense) |
| 2025-08-01 | 1447-02-06 | 35,000,000 | meets → **new** start |

**Expected:** `hawlRunning` from 2025-08-01 (6 Safar 1447), anniversary **2026-07-22** (6 Safar 1448). `interruptedOn` 2025-06-15. The first hawl's anniversary (2026-01-21) is abandoned, not resumed (HWL-04).

## FX-07 — Spending that does not interrupt (half-up rounding)

This is FX-03 plus an expense on 2025-06-15 of 4,999,980.

| Date | Hijri | Base | Class |
|---|---|---|---|
| 2025-06-15 | 1446-12-18 | 35,000,020 | meets (continuity holds) |
| 2026-01-21 | 1447-08-02 | 35,000,020 | anniversary |

Zakat exact = 35,000,020 / 40 = 875,000.5. Half-up gives **875,001** (8,750.01 THB), with rounding flagged.
**Expected:** `dueProvisional`.

## FX-08 — New salary receipts under the proposed rule

This is FX-03 plus receipts of 3,000,000 each on 2025-05-25 (salary), 2025-09-25 (salary), and 2025-12-25 (gift). A benchmark is recorded on each event date and on the anniversary.

| Date | Hijri | Base |
|---|---|---|
| 2025-02-01 | 1446-08-02 | 40,000,000 (start) |
| 2025-05-25 | 1446-11-27 | 43,000,000 |
| 2025-09-25 | 1447-04-02 | 46,000,000 |
| 2025-12-25 | 1447-07-05 | 49,000,000 |
| 2026-01-21 | 1447-08-02 | 49,000,000 (anniversary) |

**Expected (RCP-01, proposed):** `dueProvisional`, zakat 49,000,000 / 40 = **1,225,000**. The three receipts are itemised in the explanation.
**Alternative (RCP-02, per-receipt hawl, not executed):**
- 1,000,000 on 2026-01-21 for the original 40,000,000.
- 75,000 on each receipt's own anniversary, each conditional on nisab continuity until then: 2026-05-14 (27 Dhu al-Qa'dah 1447), 2026-09-15 (2 Rabi' al-Thani 1448), and 2026-12-15 (5 Rajab 1448).

If continuity holds, the total is the same, but the due dates differ. Under RCP-02, paying all 1,225,000 on 2026-01-21 would be advance payment (DEB-03).

## FX-09 — Assessed as due, then later spending

This is FX-03 plus an expense on 2026-02-10 of 30,000,000.

| Date | Hijri | Base | Class |
|---|---|---|---|
| 2026-01-21 | 1447-08-02 | 40,000,000 | anniversary → assessment 1,000,000; next hawl starts |
| 2026-02-10 | 1447-08-22 | 10,000,000 | below → the new hawl is interrupted |

**Expected:** `belowNisab` for the current period. `assessments` still lists the 2026-01-21 `dueProvisional` result with **1,000,000 outstanding**. The later spending does not erase it, and it is not subtracted from future bases (DEB-04, DEB-05).

## FX-10 — Gold-price-only threshold change

Opening 2025-01-05: 20,000,000. Income 2025-02-01: 15,000,000, giving 35,000,000. Benchmark 4,000/g until 2025-07-01, when it rises to 4,200/g. No balance change.

| Date | Hijri | Base | Threshold | Class |
|---|---|---|---|---|
| 2025-02-01 | 1446-08-02 | 35,000,000 | 34,000,000 | meets → start |
| 2025-07-01 | 1447-01-05 | 35,000,000 | 35,700,000 | below |

Cause test (EVAL step 5): with the price held at 4,000/g the point still meets nisab, so the drop is price-only.
**Expected:** `needsReview`, reason `benchmarkOnlyCrossing`. The hawl is neither interrupted nor confirmed.
**Alternatives:**
- THR-01 (a): `belowNisab`, interrupted 2025-07-01.
- THR-01 (b): `hawlRunning`, anniversary 2026-01-21.

## FX-11 — Foreign-currency balance with a missing rate

- Bank (THB) opening 2026-02-01: 30,000,000.
- USD e-wallet opening 2026-02-01: a confirmed 0.00 USD. A zero needs no rate.
- USD receipt 2026-03-01: 1,500.00 USD (150,000 USD minor).
- No FX rate is recorded for 2026-03-01.

| Date | Hijri | Base | Class |
|---|---|---|---|
| 2026-02-01 | 1447-08-13 | 30,000,000 | below |
| 2026-03-01 | 1447-09-12 | unknown. Known THB subtotal 30,000,000; unconverted USD 1,500.00 | unknown |

**Expected:** `needsReview`, reason `missingFxRate`. The known subtotal is shown and is never called the base. No rate is carried forward or defaulted to zero.
**Variant:** the user supplies 3,500 THB / 100 USD dated 2026-03-01. Then 150,000 × 35 = **5,250,000** THB minor, and the base is 35,250,000. The result is `hawlRunning` from 2026-03-01, anniversary 2027-02-19.

## FX-12 — Hijri year boundary

Opening 2026-06-01: 30,000,000. Income **2026-06-16 at 23:30 Asia/Bangkok** (16:30Z): 5,000,050.

| Date | Hijri | Base | Class |
|---|---|---|---|
| 2026-06-01 | 1447-12-15 | 30,000,000 | below |
| 2026-06-16 | **1447-12-30** | 35,000,050 | meets → start |
| 2027-06-05 | **1448-12-29** | 35,000,050 | anniversary (clamped) |

- **Date boundary (CAL-02):** the civil date in the captured zone is 2026-06-16, which is 30 Dhu al-Hijjah 1447. That day exists because 1447 is a leap year. Sunset is ignored.
- **Anniversary (HWL-07):** 30 Dhu al-Hijjah 1448 does not exist, because 1448 is a common year (`(14+11·1448) mod 30 = 12`). The day clamps to `min(30, 29) = 29`. `hijriToJdn(1448,12,29) = 29 + 319 + 6 + 512,238 + 531 + 1,948,439 = 2,461,562`, which is **2027-06-05**.
- **Zakat:** 35,000,050 / 40 = 875,001.25. Half-up gives **875,001**.
- **Expected:** `dueProvisional`.
- **Negative checks:** an implementation is wrong if it yields 2027-06-16 (+1 Gregorian year, 11 Muharram 1449) or 2027-06-06 (+355 days, i.e. the length of 1447, or mapping the missing day to 1 Muharram 1449). On this input, +354 days happens to land on the right day. That is a coincidence, not the method.
- **Alternative (CAL-02, sunset boundary):** the 23:30 event falls on 1 Muharram 1448, and the anniversary is 1 Muharram 1449 (daytime 2027-06-06).

## FX-13 — Thai 96.5% bar quote and a one-satang boundary

Benchmarks on 2026-02-01 and 2026-03-01: 58,970.00 THB per 15.244 g at 96.5%.

`T_exact = 85,000 × 5,897,000 × 1000 / (15,244 × 965) = 25,062,250,000,000 / 735,523 ≈ 34,074,053.43`

- The ceiling threshold is **34,074,054** (340,740.54 THB).
- The baht-weight factor is about 5.7782. The PRD's illustrative 5.66 × 58,970.00 = 333,770.20 is **not used** (NIS-03).

| Date | Hijri | Base | Threshold | Class |
|---|---|---|---|---|
| 2026-02-01 | 1447-08-13 | 30,000,000 | 34,074,054 | below |
| 2026-03-01 | 1447-09-12 | 34,074,053 | 34,074,054 | below (one satang short) |
| 2026-03-10 | 1447-09-21 | 34,074,054 | 34,074,054 | meets → start (benchmark from 2026-03-01, 9 days old) |

**Expected:** `hawlRunning`, start 21 Ramadan 1447, anniversary 2027-02-28.

## FX-14 — Declared investment valuation causes the crossing

- Bank opening 2026-02-01: 30,000,000. Fund (investment) opening 2026-02-01: 3,000,000.
- DCA transfer bank→fund 2026-03-01: 500,000.
- Fund valuation 2026-03-15: target 4,500,000, a derived +1,000,000 adjustment.

| Date | Hijri | Base | Base without investments | Class |
|---|---|---|---|---|
| 2026-02-01 | 1447-08-13 | 33,000,000 | 30,000,000 | below (not investment-sensitive) |
| 2026-03-01 | 1447-09-12 | 33,000,000 | 29,500,000 | below. The transfer has no hawl effect (MIX-02). |
| 2026-03-15 | 1447-09-26 | 34,000,000 | 29,500,000 | meets (equal to the threshold, NIS-06), but caused by the valuation |

**Correction (2026-10-17):** the 2026-03-15 base was first published as 34,500,000. The inputs give 29,500,000 (bank) + 4,500,000 (fund valuation target, which replaces the 3,500,000 balance) = **34,000,000**. The same fix was made in `fixtures.json` (`expectedTimeline` and `expected.selectedBaseMinor`). The executable fixture runner found the defect. The inputs are unchanged. The base now equals the 34,000,000 threshold, so it still meets nisab (NIS-06), and the status and reason do not change.

**Expected:** `needsReview`, reason `declaredInvestment` (INV-02, HWL-06).
**Alternative (INV-02 (a), open decision D-POL-04):** `hawlRunning` from 2026-03-15, anniversary 2027-03-05.

## FX-15 — Inclusion toggle alone

- Bank opening 2025-01-05: 25,000,000. Savings opening 2025-01-05: 5,000,000.
- Income into savings 2025-02-01: 10,000,000. The base is 40,000,000, and the hawl starts.
- On 2025-06-01 the user changes savings to **excluded**. Ownership is unchanged.

The selected base on 2025-06-01 is 25,000,000, below the threshold. Owned wealth is still 40,000,000. Cause test: with the selection held, the point still meets nisab.
**Expected:** `needsReview`, reason `scopeChangeOnly`. The hawl is not interrupted (SCO-02).

## FX-16 — Same-day date-only movements of unknown order

- Opening 2025-01-05: 30,000,000.
- Income 2025-02-01: 6,000,000. The base is 36,000,000, and the hawl starts.
- On 2025-06-15 (date-only): an expense of 3,000,000 and an income of 2,000,000.

The closing base is 35,000,000, which meets nisab. The worst-case minimum is `36,000,000 − 3,000,000 = 33,000,000`, which is below (CHR-01).
**Expected:** `needsReview`, reason `chronologyUnknown`.
**Variant 0:** with confirmed instants (income 09:00, expense 18:00) the sequence is 36,000,000 → 38,000,000 → 35,000,000. The base never falls below nisab during the day. The result is `hawlRunning`, anniversary 2026-01-21.
**Variant 1 (dipping order, added 2026-10-17, OPEN):** with confirmed instants (expense 09:00, income 18:00) the sequence is 36,000,000 → **33,000,000** → 35,000,000. With confirmed times the intraday minimum counts for continuity (HWL-03). The 09:00 expense is a supported spending event, so the hawl that started 2025-02-01 is **interrupted** on 2025-06-15 and its anniversary 2026-01-21 is abandoned (HWL-04). The 18:00 income is a supported receipt that reaches nisab again after a known below-nisab moment, so a **new** hawl starts on 2025-06-15 (18 Dhu al-Hijjah 1446), anniversary **2026-06-04** (18 Dhu al-Hijjah 1447). The point's transition is `interrupted`; the result is `hawlRunning` with `interruptedOn` and `hawlStart` both 2025-06-15. Before the review the evaluator checked only the closing base and kept the 2025-02-01 hawl, while the same movements without times gave `needsReview`. **Alternatives:** (a) closing base only (the previous behaviour); (b) `needsReview` for any confirmed intraday dip; (c) a restart only from the next day.

## Changes after the independent domain review (2026-10-17)

The review found evaluator defects, not arithmetic errors in the published values. No existing `expected` or `expectedTimeline` value changed. The fixture changes are:

- **Per-point reasons.** Every review point now lists its reasons (`reasons` on FX-05, FX-10, FX-11, FX-14, FX-15, and FX-16 timeline points). The runner checks every point's reasons; a point without the key must have none.
- **Assessment detail.** Every assessment (FX-03, FX-07, FX-08, FX-09, FX-12) now states `hawlStart`, `evidence`, `reasons`, and `receipts`, and the runner checks all four. FX-08 lists its three receipts; the others have none.
- **FX-16 variant 1** (dipping order), described above. It is the only new behaviour shown by a fixture. The other review fixes (an asserted hawl whose anniversary is not after the first record, assertion conflicts only on or after the asserted date, negative balances, specified amounts above the owned balance, conflicting FX rates, threshold overflow, and the CHR-01 minimum with same-day targets) are covered by host regression tests (`test/zakat/domain_review_test.dart`), because no published fixture exercises them.

## Approval

| Field | Value |
|---|---|
| Fixtures approved by | none |
| Approval date | none |
| Changes required by reviewer | none recorded |
