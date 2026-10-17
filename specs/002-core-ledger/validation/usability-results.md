# T039 / ACC-13: usability study results

**Status: NOT RUN.** No participant has been recruited, contacted or consented, and no session has taken place. ACC-13 and T039 are open, and the `tasks.md` checkbox was not changed. This file is the analysis template for [usability-protocol.md](usability-protocol.md). Fill it in only with observed results. Never add developer assertions, developer walkthroughs or estimates.

Repository rule: no names, contact details, signatures, recordings or financial information go in this file. Rows use only pseudonymous codes (P01–P10).

## 1. Predeclaration record (fill in BEFORE the first recruitment message)

| Item | Value |
|---|---|
| Protocol file SHA-256 (`usability-protocol.md`) at freeze | |
| Freeze date (UTC) | |
| Build under test: version, Android APK SHA-256, iOS build number, git commit | |
| Build mode (D-UX-6) | |
| Devices: Android model/OS build; iOS model/OS build (substitutes, if any, as declared for T038) | |
| Allocation rule | Own daily platform; Thai-primary → Thai UI (protocol §3) |
| Task 1 instruction, stop rule, cut-off | Protocol §7.1 (unchanged / changes: …) |
| Task 2 questions and rubric | Protocol §7.2 (unchanged / changes: …) |
| Pilot run? Date; changes made after the pilot (before freeze) | |
| Decisions D-UX-0 … D-UX-10 (value + who decided + date) | |
| Recruitment authorization: who authorized, date, channels | |
| Thai materials native review: reviewer role, date | |

## 2. Recruitment and sample

| Count | Value |
|---|---|
| Screened | |
| Eligible | |
| Consented | |
| Started Task 1 (scored) | |
| Completed both scored tasks (denominator; must be 10) | |
| Thai-primary among the scored (must be ≥5) | |
| Replaced before Task 1 (withdrawal/technical), with reasons | |
| Withdrew data after the session (count only) | |
| Technical sessions (app defect), with defect IDs | |

## 3. Per-participant record (scored)

Time is in seconds, to 0.1 s; `—` if not finished. "Coached" means the task failed under protocol §7.4. Scorer columns record D/U/V as P/F.

| Code | UI language | Thai-primary | Platform / device | Accessibility setting | T1 time (s) | T1 correct entry (type/amt/acct/date) | T1 coached | **T1 pass** | Scorer A D/U/V | Scorer B D/U/V | Third scorer | **Final D/U/V** | **T2 pass** | Notes (no financial content) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| P01 | | | | | | | | | | | | | | |
| P02 | | | | | | | | | | | | | | |
| P03 | | | | | | | | | | | | | | |
| P04 | | | | | | | | | | | | | | |
| P05 | | | | | | | | | | | | | | |
| P06 | | | | | | | | | | | | | | |
| P07 | | | | | | | | | | | | | | |
| P08 | | | | | | | | | | | | | | |
| P09 | | | | | | | | | | | | | | |
| P10 | | | | | | | | | | | | | | |

**Failure reasons** for each failed attempt (required, because failures must be reported): code, task, reason (time / wrong type / wrong amount / wrong account / wrong date / draft only / duplicate / gave up / coached / no response / crash), and what happened.

## 4. Results against thresholds

| Criterion | Threshold | Passes / scored | Met? |
|---|---|---|---|
| C1: correct unaided expense ≤15.0 s | ≥ 8 / 10 | __ / __ | |
| C2: D ∧ U ∧ V | ≥ 8 / 10 | __ / __ | |
| Thai-primary participants | ≥ 5 | __ | |
| Scored participants | = 10 | __ | |

The two criteria are judged independently. If there are fewer than 10 scored participants, or either threshold is missed, **T039 stays open**.

**Breakdown (context only; the thresholds apply to the total):**

| Group | n | C1 passes | C2 passes | C2 component failures (D / U / V) |
|---|---|---|---|---|
| Thai UI | | | | |
| English UI | | | | |
| Android | | | | |
| iOS | | | | |

**Scorer agreement (Task 2):** components scored by both scorers __; agreements __; disagreements resolved by the third scorer __; resolved as fail because no third scorer was available __.

**Context statement (keep it):** 8/10 meets the prototype threshold but is not a population estimate (exact 95% CI for 8/10 is about 44–97%). The study does not show demand, adoption or retention.

## 5. Unscored exploratory tasks

| Task | Story | Completed unaided | Assisted (level 1/2/3) | Not completed | Blocked | Recurring confusion |
|---|---|---|---|---|---|---|
| U1 DCA + fee | 3 | | | | | |
| U2 Valuation + coverage | 4 | | | | | |
| U3 Find in history | 2 | | | | | |
| U4 Monthly template | 2 | | | | | |
| U5 Add e-wallet + selection | 1 | | | | | |
| U6 Correction | 5 | — | — | — | Blocked by T033 | — |

U1 follow-up ("Did your spending go up by 5,000?"): correct answers __ / __.

## 6. Debrief and wording findings

- Ease of recording lunch (1–7): median __, range __.
- Wording problems reported: key (if identifiable), language, quote (anonymized, with consent), count. Feed these into [thai-string-review.md](thai-string-review.md) and the accessibility defect log.

## 7. Deviations, incidents and limitations

| Date | Type (protocol deviation / incident / limitation) | Description (no personal or financial content) | Effect on results |
|---|---|---|---|

## 8. Ethics checklist completion

Copy protocol §13 here with each box ticked, plus the dates on which recordings and the link list were deleted.

## 9. Conclusion

To be written only after §§2–8 are complete. State plainly whether ACC-13 is met for C1 and for C2 separately, and what remains open.
