# Technical-plan acceptance and task-generation checks

**Finalized:** 2026-10-06. **Scope:** Core-ledger prototype only.

Checked planning items mean the required design is documented. Unchecked runtime items are future implementation work, not failed tests or optional work. Task generation must retain their IDs and evidence requirements.

## Planning readiness

- [x] PLAN-01 Feature boundary, constitution alignment and remaining production requirements are explicit in [plan.md](../plan.md).
- [x] PLAN-02 Preferred dependencies have upstream references and a blocking device-feasibility phase in [research.md](../research.md).
- [x] PLAN-03 [Data model](../data-model.md) defines precision, date evidence, ownership, coverage, selection history and aggregation.
- [x] PLAN-04 Atomic commands, durable retries, correction history and failure results are defined in [contracts](../contracts/ledger.md).
- [x] PLAN-05 Key unavailability, initialization, backup exclusions, lifecycle and interrupted deletion have explicit acceptance gates.
- [x] PLAN-06 Every FR-001–021 has an acceptance mapping; the six specification success criteria have protocols below.
- [x] PLAN-07 Future commands and device journeys are documented without claiming execution in [quickstart.md](../quickstart.md).

## Runtime acceptance matrix — all pending (evidence status below the table)

| ID | Requirement / spec success criterion | Required evidence and passing outcome |
|---|---|---|
| ACC-01 | FR-001–002, SC-1 | Offline profile and supported account creation on both platforms in Thai/English, no registration, no unsupported account type or verification claims. |
| ACC-02 | FR-003–005, SC-1 | Exact tests: 169,000 + 300,000 = 469,000 THB; 100,000 at 50% ownership then 5,000 owned withdrawal = 45,000. Reject invalid precision/overflow and specified amount above owned value. Missing selection/FX remains incomplete, excluded zero is explicit. |
| ACC-03 | FR-006, SC-1 | Portfolio 100,000 vs holdings 60,000 + 40,000 counts 100,000 in either mode. Mismatched 110,000 portfolio blocks a complete switch until explained reconciliation. Historical corrections and dated income/expense queries remain single-counted. |
| ACC-04 | FR-007–009, SC-1 | Draft/template never posts itself. Income/expense/refund/reversal retain explicit types. Filters and revision-bound pagination return expected records. Partial refund 200 on expense 1,000 yields net expense 800 once. No transfer/valuation enters income. |
| ACC-05 | FR-010–013, SC-1/2 | Transfer 10,000 plus 25 fee between owned THB accounts reduces wealth by 25 only. Cross-currency fixture: 3,500 THB out / 100 USD in plus 10 THB fee; retain both amounts and 35 THB/USD implied rate. Missing dated reporting FX yields incomplete aggregate. Include partial/full sales and untracked-endpoint resolution. |
| ACC-06 | FR-014–017, SC-1 | Opening 100,000, covered transfer in 10,000, observed target 115,000 gives adjustment 5,000. Correct covered transfer to 8,000: adjustment becomes 7,000, target remains 115,000. Unresolved coverage stays reviewable. Test same-day order ambiguity, future drafts, timezone changes and Buddhist-era input. |
| ACC-07 | FR-015/017, SC-1 | Specified 30,000 on owned 100,000 becomes stale after +1,000 and stays stale after −1,000; excluded from current known subtotal until reconfirmed. Backdated correction affects relevant confirmations only. |
| ACC-08 | FR-010/017/018, SC-2 | Inject failure before write, between paired legs, before receipt, after receipt before commit, and after commit before acknowledgement. For insert/edit/void: either entire old or entire new operation survives. Same-ID retry returns original result despite stale expected revision; changed payload conflicts. No duplicate or partial records. |
| ACC-09 | FR-018/020, SC-3 | Physical Android/iOS release cipher checks, correct/wrong/absent key, private-file inspection, marker search in DB/sidecars/temp/logs, backup and transfer inspection. No readable financial marker, plaintext schema or financial network payload. Test production packaging, not just debug. |
| ACC-10 | FR-018–020, SC-1/3 | Force-stop/relaunch in airplane mode preserves committed data. Background privacy cover appears before app-switcher capture. Unavailable keys never create an empty replacement. Orphan-key/database states expose safe recovery. Encrypted drafts survive; unprotected OS restoration contains none. |
| ACC-11 | FR-019, SC-1/3 | Archive keeps balance/history. Confirmed deletion interrupted at each file/key/marker boundary resumes and verifies removal, without deleting another dataset generation. No deletion-success claim while remnants remain. |
| ACC-12 | FR-020, SC-5 | VoiceOver/TalkBack core journeys on physical devices in both languages, maximum supported text scaling, labelled fields/errors and non-color-only review states. Capture checklist and redacted screenshots using synthetic data. |
| ACC-13 | SC-4 | Usability protocol below passes both independent 80% thresholds. Record sample, consent and counts, including failed attempts. |
| ACC-14 | SC-6 | Performance protocol below meets dashboard and recalculation acceptance on both baseline devices. |
| ACC-15 | FR-021 | Product text and code tests show no Nisab/Hawl/due state or religious eligibility certification. Ledger works without approved assessment policy. |

- [ ] ACC-01–08: Automated domain, widget and persistent-repository evidence captured.
- [ ] ACC-09–12: Native release/privacy/lifecycle/accessibility evidence captured.
- [ ] ACC-13: Observed usability evidence captured.
- [ ] ACC-14: Performance measurements captured.
- [ ] ACC-15: Scope/wording checks captured.

### Evidence status (2026-10-11, incomplete handoff)

**2026-10-17:** "physical" in ACC-09, ACC-12 and the baseline devices is satisfied by emulator-substituted evidence for this prototype, per the prototype device policy in [plan.md](../plan.md) Phase 1. A physical run is still required before any distributable build.

This adds status only; the criteria above are unchanged. Per-ACC links and missing items are in [validation/README.md](../validation/README.md). Evidence is host, emulator or simulator, never physical device, so no box above is ticked.

| ACC | Status |
|---|---|
| ACC-01–08 | Automated evidence passes: host, Android API 36 and API 24 emulators (debug and profile) and the iOS 18.6 simulator (debug), per [automated.md](../validation/automated.md). Physical-device runs are outstanding. |
| ACC-09 | Emulator and simulator storage and privacy suites pass; release APK has no `INTERNET`. **Physical release-build inspection not run** (T036). |
| ACC-10 | Airplane-mode force-stop/relaunch passes on both Android emulators. Physical devices, iOS OS-level kill and app-switcher capture are outstanding. |
| ACC-11 | Deletion and resume suites pass (host, emulators, simulator). Physical devices outstanding. |
| ACC-12 | Not run. Protocol in [accessibility.md](../validation/accessibility.md). |
| ACC-13 | Not run. Study pack in [usability-protocol.md](../validation/usability-protocol.md); needs recruitment authorization. |
| ACC-14 | Early probe only ([performance.md](../validation/performance.md)); baseline devices not available. |
| ACC-15 | Automated scope and wording checks pass (`test/release_scope_test.dart`). Participant understanding (T039) outstanding. |

ACC-09/10 additionally inject a corrupted database with a valid key and a storage read/I/O failure. Both must preserve the dataset and show unavailable/recovery status, never an empty replacement or zero wealth. ACC-10/11 exercise confirmed reset without decrypting/opening the database, interruption at every deletion boundary, stale generation tokens, and missing/inconsistent marker identity. Only the matching app-owned dataset/key scope may be removed; identity conflicts preserve files and require recovery assistance.

## Reference devices and performance protocol

Baseline physical devices: Pixel 6a running Android 14 and iPhone 11 running iOS 17. These are selected test targets, not devices verified as available. Also test configured minimum OS levels (candidate Android API 24 / iOS 15) in emulator/simulator and a current supported OS on each platform. Phase 1 records exact patch versions. If a baseline cannot be obtained, document a replacement of comparable or lower performance before measurement; do not switch baselines after a failed result to obtain a pass.

Use 50 accounts and 10,000 logical operations, with transfers/fees, dated FX, observations and corrections in a deterministic synthetic seed committed with the tests. Record actual revision/movement counts. Use release builds for acceptance and profile mode for diagnosis, with no debugger attached for timing. Keep power mode, battery/thermal state and fixture constant; document them.

- Dashboard: 10 cold launches after force-stop. From launch to interactive recorded balances, filters and review state, each must be within 2 seconds; no launch is counted complete while its visible total is stale without a pending label.
- Replay: five full recalculations after warm-up. Each finishes within 3 seconds **or** displays progress within 300 ms, remains interactive (navigation acknowledgement within 300 ms), and eventually publishes the current complete revision. A 30-second timeout fails the run; responsiveness alone does not excuse a stuck replay. Navigation does not cancel committed work or its projection rebuild.
- Supplementary engineering targets: p95 of at least 30 warm overview reads below 300 ms and ordinary entry commits below 500 ms. Report these separately; they do not replace specification acceptance.

## Usability protocol

Recruit 10 consenting intended personal-ledger users who did not build the app, including at least five Thai-primary participants. Declare the script and device allocation before recruitment; use synthetic balances only. Give the same brief onboarding, then no coaching during scored tasks. Record language/device and any accessibility needs, not personal financial records.

1. From the overview, ask each participant to record one supplied routine expense. Time instruction completion to correct confirmed entry. At least 8 of 10 must finish unaided within 15 seconds.
2. Show recorded wealth, selected amount, one excluded item and one undecided item. Ask participants to explain the difference and whether the app has verified religious eligibility. At least 8 of 10 must identify the distinction, uncertainty and lack of verification correctly using a predeclared scoring rubric.

Score the two criteria independently. No response, wrong account/amount, coaching or an unfinished task counts as failure. Developer walkthroughs do not count as participants. This small prototype study does not establish demand or retention.

## Task-generation contract

ACC-06 also requires a pasted `03/04/2026` date to remain a non-posting draft until the user chooses March 4 or April 3 explicitly. Test invalid dates, explicit Buddhist-era confirmation and persistence of the selected interpretation after locale/timezone changes. This covers FR-020 without adding import scope.

Generate tasks in Phase 1 → 2 → 3 → 4 → 5 dependency order, keeping the encryption feasibility gate blocking downstream application integration. Every implementation task must name its files, relevant FR/ACC IDs, prerequisites, test/evidence command or manual procedure, and a concrete done condition. Separate device/manual evidence from automated tests. Include failure-path tasks, migration tasks and localization/accessibility work explicitly.

Do not mark runtime checks complete during task generation. Do not add feature scope or dependencies merely to fill a template. Exact version pins and native configuration belong to the feasibility tasks. A production-release task cannot be closed by these prototype checks alone.

## Planning verification evidence — 2026-10-06

Independent read-only review found and resolved missing ambiguous-date confirmation, undefined cancellation wording, unavailable-dataset reset semantics and corrupt-database/I/O acceptance cases. Final review found no remaining material planning blocker.

Local validation passed: relative Markdown links, unresolved template-marker checks, acceptance IDs, arithmetic examples, byte-identical PRD copies, all 58 preserved PRD/application file hashes and `git diff --check`. Flutter/Dart were unavailable on PATH; no mobile build, analyzer, runtime test or device acceptance was executed. The canonical work-state tools were unavailable in this session; this checklist records document readiness only.
