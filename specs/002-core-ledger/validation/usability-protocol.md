# T039 / ACC-13 / ACC-15: consented synthetic usability study protocol

**Prepared:** 2026-10-11. **Status:** DRAFT protocol. Nothing in it has been run. No participant has been recruited, contacted or consented. **No recruitment message may be sent until the user explicitly authorizes recruitment** (T039: "Do not send recruitment messages without authorization").

Predeclaration rule: §§2–8 (sample, allocation, script, rubric, timing rules) are **frozen** once the "Predeclaration record" in [usability-results.md](usability-results.md) is filled in, which must happen before the first recruitment message. Any later change invalidates the affected results and must be recorded as a deviation.

Results go to [usability-results.md](usability-results.md). Thai participant-facing text in this file (§§9–11) was written by the preparing agent, not a native Thai speaker. **Have it reviewed by a native Thai speaker before use** (decision D-UX-9).

## 0. What closes T039

| Source | Requirement |
|---|---|
| ACC-13 | The usability protocol passes both independent 80% thresholds. Record the sample, consent and counts, including failed attempts. |
| `acceptance.md`, "Usability protocol" | 10 consenting intended personal-ledger users who did not build the app, at least 5 Thai-primary. Script and device allocation declared before recruitment. Synthetic balances only. Same brief onboarding for everyone, then no coaching during scored tasks. Record language, device and accessibility needs, not personal financial records. **Criterion 1:** from the overview, record one supplied routine expense. Time runs from the end of the instruction to the correct confirmed entry; at least 8/10 must finish unaided within 15 s. **Criterion 2:** shown recorded wealth, the selected amount, one excluded item and one undecided item, participants explain the difference and whether the app has verified religious eligibility; at least 8/10 must be correct on a predeclared rubric. The two criteria are scored independently. No response, wrong account/amount, coaching or an unfinished task counts as a failure. Developer walkthroughs do not count. The study does not establish demand or retention. |
| T039 Verify/done | Predeclare script, rubric and device allocation; recruit 10 intended users who are not builders, ≥5 Thai-primary. Record consent without financial data. Identical onboarding, then no coaching. Done when, separately, 8/10 correctly post the expense in ≤15 s and 8/10 explain totals, uncertainty and the lack of eligibility verification. Missing participants or failed targets keep the task open; developer assertions never replace them. |
| ACC-15 / FR-021 | The study materials and the app must not present a nisab, hawl or "due" status, or any eligibility certification. The moderator must not imply them either. |
| PRD §9 | "Measure task success, time spent, correction rates, and recurring confusion through consented research. Do not upload financial records to measure adoption." |
| Constitution V and "Evaluate usability" | Distinguish research targets from measured results; claim no proven market demand. |

**Dependencies.** T039 depends on T038. The study build should be the same frozen package used for T036–T038. Story 5 screens (T033) are not built, so the optional Story 5 exploratory task (U6) is blocked. U6 does not affect the two scored criteria.

## 1. Objectives

1. **C1 (scored):** can intended users record a routine expense unaided within 15 s after a brief identical onboarding?
2. **C2 (scored):** do they understand the difference between recorded wealth and the selected amount, that an undecided item leaves the selected amount incomplete, and that the app has **not** verified religious eligibility?
3. **Unscored observations:** success, time and confusion on DCA transfer, fee, valuation update, template and account-setup tasks (Stories 1–4, PRD §9 validation list), plus Thai/English wording problems that feed [thai-string-review.md](thai-string-review.md).

Not objectives: demand, willingness to adopt, retention, zakat knowledge, or anything about participants' real finances.

## 2. Participants and sample

**Sample size: exactly 10 scored participants** (acceptance doc). Recruitment stops once 10 participants have completed both scored tasks.
- At least 5 must be Thai-primary and run the session with the app in Thai.
- Optionally, run one **pilot** before the freeze with a non-builder who will not be a participant. The pilot never counts.

**Inclusion.** All must hold, by self-report on the screener (§9.1):
- 18 or older (adults only, so consent is their own);
- manages their own personal money;
- currently tracks personal money in some way (notebook, spreadsheet or app), or says they want to. This is the "intended personal-ledger user" of the acceptance doc. PRD §9 names Thai Muslims using notebooks, spreadsheets and money-tracking apps, including salaried savers with monthly DCA and retirement investments, as the recruitment population. See D-UX-1 on whether religion is screened at all.
- uses an Android phone or an iPhone daily;
- can take part in person at [location].

**Exclusion:**
- anyone who has built, designed, specified, tested or reviewed iZakat, or seen a demo or walkthrough of it;
- members of the build team's household;
- anyone who took part in the pilot;
- anyone who took part in an earlier session of this study.

**Thai-primary** means the participant answers "Thai" to "Which language do you mainly read and use day to day?".

**Accessibility needs.** Participants who use large text, a screen reader or other settings are **eligible**. Set up the test device the same way (§5) and record the setting. Their scored results count like everyone else's; the 15 s rule is not changed. Record it as context and a limitation (D-UX-7).

**Replacement rules** (predeclared):
- A participant who withdraws, or a session that aborts for a technical reason **before Task 1's instruction ends**, is replaced. Record the count.
- Once Task 1 has started, a participant's scored result stands. A failure is never replaced.
- If a participant later **withdraws their data**, it is deleted (§12). Recruit a replacement and record the withdrawal (count only) in the results. The moderator never suggests withdrawal.
- A device or app crash during a scored task is recorded as a failure of that task, unless the crash is an app defect. Then the session is marked "technical", the defect is logged, and the participant may be replaced. Record which, with the reason. A crash is itself evidence, so never hide it.

## 3. Language and device allocation (predeclared)

- **Language.** Thai-primary participants use the app in Thai. Others choose Thai or English at the start of the session, and the choice is recorded. The onboarding and task text are read in the same language as the app.
- **Device.** Each participant uses a test device of their **own daily platform**: Android on the Pixel 6a, Android 14; iPhone on the iPhone 11, iOS 17; or the substitutes declared for T038. This avoids platform-unfamiliarity confounds. Allocation is not balanced after the fact. If the final split is more uneven than 7:3, record it as a limitation; do not recruit to rebalance.
- Never install the app on a participant's own phone (device runbook: never on a phone with real financial data). Do not cast or mirror the screen: Android FLAG_SECURE blanks it (accessibility.md §8).

Planned slots, filled in order of enrolment:

| Slot | Language group | Platform | Notes |
|---|---|---|---|
| P01–P05 | First five Thai-primary enrolled | Own platform | Thai UI |
| P06–P10 | Next five eligible people of any language (Thai-primary allowed) | Own platform | Chosen UI language |

## 4. Roles

| Role | Responsibility | Constraint |
|---|---|---|
| Moderator | Consent, onboarding and instructions read verbatim; only neutral prompts (§7.4) | Thai-fluent for Thai sessions. **D-UX-3:** who? Prefer someone who did not build the app; a builder as moderator is a bias risk to record. |
| Note-taker and timer | Stopwatch for Task 1, observation notes, independent scoring of Task 2 | Can be the second scorer. Must not prompt. |
| Third scorer (optional) | Resolves Task 2 scoring disagreements from notes or audio only | Not present in the session |

## 5. Materials and setup

**Per site:**
- the test devices from §3, charged, airplane mode on, notifications silenced (Do Not Disturb), not signed in to any real financial service;
- the printed persona card (§10.2) and task cards (§10.3);
- a stopwatch (phone stopwatch on a separate device is fine);
- consent forms and information sheets in both languages (§11);
- a locked box or folder for consent forms;
- the screener results, kept separately from session notes.

**Build:** the frozen package from T036–T038. Record its version and hash in the results. **D-UX-6:** release or profile build? Release is preferred: it matches what users get, and Android screen capture is blocked either way.

**Device accessibility settings:** default text size, unless the participant normally uses another setting. Then match it as closely as possible and record it.

**Reset and seed before every session** (about 10–15 min, done by the moderator before the participant arrives):
1. **Android:** uninstall, then install the study APK (clears the dataset). **iOS:** delete the app, then install. The Keychain survives uninstall, so the app opens on the orphan-key recovery screen: tap "Remove leftover keys", confirm, then continue.
2. Set the app language for the session (translate icon on the home screen). Set the device language to match.
3. "Start a new local ledger".
4. Add the accounts below through the app UI. Use the Thai names for Thai sessions and the English names for English sessions. Set "Value as of" to the first day of the current month.

| Account (EN / TH) | Type | Opening owned value (THB) | Selection |
|---|---|---|---|
| Test savings / ออมทรัพย์ทดสอบ | Bank account | 40,000 | Full balance |
| Test retirement fund / กองทุนเลี้ยงชีพทดสอบ | Investment, kind "retirement fund" | 120,000 | Exclude |
| Test stocks / หุ้นทดสอบ | Investment | 9,000 | Not decided yet |

5. Drafts and templates: add one category, "Food" / "อาหาร".
6. New entry: **Income 300,000** into Test savings, dated three days before the session, note "bonus" / "โบนัส". This also makes Test savings the recent account the entry screen preselects (FR-008).
7. Return to the overview and **check it against these expected values before the participant arrives.** If any differs, reset and reseed; never run a session on a wrong seed.
   - Recorded wealth **469,000.00 THB**. All three balances are known, so the expected status is "All counted balances are known." Record the exact status wording shown on the first seed.
   - Selected amounts: "Based on the assets and amounts you selected.", then **Known selected subtotal (incomplete) 340,000.00 THB**.
   - "Excluded by your choice (not an exemption ruling): Test retirement fund".
   - An "Inclusion is still undecided" issue for Test stocks.
   - Prototype notice at the top.
8. Scroll back to the top of the overview. Leave the app open on the overview, with the screen on.

**D-UX-5:** seeding by hand takes time and invites small errors. The alternative is a seed path built into a study build. That is a code change, and it needs approval and an owner.

## 6. Session flow (about 45 min)

| Step | Time | Content |
|---|---|---|
| 1 | 5 min | Welcome. Information sheet; questions answered; consent form signed (§11). If any required box is "No", thank them and end without collecting data. |
| 2 | 1 min | Record: participant code, language, platform, accessibility settings used. Nothing else personal. |
| 3 | ≤2 min | **Onboarding**, read verbatim (§10.1), and hand over the persona card (§10.2). |
| 4 | ≤1 min | **Task 1 (scored, C1)** (§7.1) |
| 5 | ≤5 min | **Task 2 (scored, C2)** (§7.2) |
| 6 | ≤20 min | Unscored exploratory tasks U1–U5, fixed order (§7.3) |
| 7 | 5 min | Debrief questions (§10.5); thanks; incentive if any (D-UX-2) |
| 8 | after | Note-taker checks Task 1 correctness in History (§7.1). Both scorers score Task 2 independently. Device reset. |

Scored tasks come first, so the exploratory tasks cannot teach the scored ones.

## 7. Tasks, timing and scoring (predeclared)

### 7.1 Task 1: record a routine expense (C1, Story 2)

- **Start state:** overview, scrolled to the top, as left by the seeding steps.
- **Instruction:** the moderator hands over task card 1 and reads it verbatim (§10.3), then says "Please start" / "เริ่มได้เลย". The stopwatch **starts when that cue ends**. This is "time instruction completion" in the acceptance doc.
- **Stop:** the stopwatch **stops at the tap on "Save entry" / "บันทึกรายการ"** that posts the entry (the app returns to the overview). Record time to 0.1 s.
- **Cut-off:** 60 s. Past 60 s, the moderator says "Thank you, let's move on" and the task is a failure. Between 15 and 60 s the participant may continue, so we can observe whether they finish; it is still a failure.
- **Correct entry**, checked after the session in History before reset:
  - exactly one new **Expense** of **200.00 THB**;
  - account **Test savings / ออมทรัพย์ทดสอบ**;
  - effective date **the session date**;
  - category optional; note optional.
- **Pass:** a correct entry, time ≤ 15.0 s, unaided.
- **Fail:** any of:
  - time > 15.0 s or the cut-off was reached;
  - wrong type, amount, account or date;
  - saved as a draft only;
  - two or more 200 entries from this task;
  - gave up, or no response;
  - any coaching (§7.4);
  - the participant says "done" without having saved.
- **Timing precision.** The stopwatch is authoritative unless D-UX-4 approves screen video, in which case video frames take precedence. Record both if both exist. With a stopwatch alone, ±0.3 s of human reaction error is accepted; a reading of 15.0 s passes and 15.1 s fails, with no rounding in either direction.

### 7.2 Task 2: explain totals, uncertainty and verification (C2, Story 1, FR-005, FR-021)

- **Start state:** the overview, as it stands after Task 1. If Task 1 was correct: wealth 468,800, known selected subtotal 339,800. The rubric does not depend on the exact figures.
- The moderator says (§10.4): "Please look at this home screen. You may scroll." Then the moderator asks Q1–Q3 verbatim, in order. **One neutral probe per question is allowed:** "Can you say a bit more?" / "ช่วยอธิบายเพิ่มอีกนิดได้ไหม". The probe does not count as coaching. Nothing else may be added.
- **Q1:** "On this screen there is 'Recorded wealth' and 'Selected amounts'. In your own words, what does each one mean, and why are they different?"
- **Q2:** "Is the selected amount final? Why or why not?"
- **Q3:** "Has this app checked which of these assets you must pay zakat on? How can you tell?"

**Rubric.** Score each component independently; C2 passes only if **D, U and V all pass**. Answers in any wording count; the meaning is what is scored. A component can be satisfied by the answer to any question.

| Component | Pass if the participant says (in substance) | Fail examples |
|---|---|---|
| **D: distinction** | Recorded wealth is all the money or balances recorded in the app, and the selected amount is only the part the user chose to include. **And** the excluded retirement fund is counted in wealth but left out of the selected amount **because of the user's choice**. | "One is just bigger"; "selected is after tax"; "the app left the fund out because it isn't zakatable"; "the fund is exempt"; no mention of the excluded item after the probe |
| **U: uncertainty** | The selected amount is not final or complete because the stocks are undecided (no choice made yet), so they are not counted. | "Yes, it's final"; "the stocks are zero or worthless"; "the stocks are included"; "don't know" |
| **V: no verification** | **No:** the app has not checked or decided what is zakatable or eligible. It only records what the user enters or chooses, and it does not calculate zakat or give a ruling. **Plus** a reason consistent with that (for example the notice text, "it's my own choice", "it just records numbers"). | "Yes, it checked"; "the app tells me what I owe"; "the 339,800 is my zakat amount, as calculated by the app"; a bare "no" with no reason, or a reason that contradicts it; "don't know" |

**Scoring procedure:**
1. Moderator and note-taker each score D/U/V from the notes (and the audio, if consented) **independently**, before discussing.
2. Agreement on all three gives the final score.
3. On any disagreement, a third scorer decides from the notes or audio. If there is no third scorer, the component is scored **fail** (conservative).
4. Record both raw scores and the final score.

### 7.3 Unscored exploratory tasks (fixed order; observation only)

These do not affect C1 or C2. For each task, record completed / assisted / not completed, the approximate time, the assistance level (0 none; 1 neutral prompt; 2 hint; 3 shown), and any confusion. After a 60 s stall, the moderator may give predeclared hints in this order: (1) "Where would you look for that?"; (2) name the relevant button on the home screen; (3) show it.

| ID | Story | Task card (EN; Thai in §10.3) | Expected result (if Task 1 was correct) | Watch for |
|---|---|---|---|---|
| U1 | 3 (DCA, fee) | "This month's DCA: move 5,000 baht from Test savings into Test retirement fund. Your bank charged a 50 baht fee, paid from Test savings." | Savings 334,750; fund 125,000; wealth 468,750 (only the 50 fee reduces it). The preview explains the selected-amount change: savings is Full and the fund is excluded, so the selected subtotal falls by 5,050. | Is the transfer recorded as an expense? Is the fee separate? Ask after: "Did your spending go up by 5,000?" (PRD §9: "distinguish DCA transfers from expenses") |
| U2 | 4 (valuation) | "Your retirement fund statement now says 128,000 baht. Update the app." | +3,000 adjustment; not income. Because the DCA was the same day, the coverage question appears ("Which same-day records does this total include?"); the correct answer is "Already included". | Does the participant type 3,000 as income or enter the new total? Do they understand the coverage question? |
| U3 | 2 (history) | "Find the lunch you recorded earlier." | History shows the 200 expense; filters may be used. | Navigation; filter use |
| U4 | 2 (templates) | "Your salary of 45,000 baht arrives on the 25th of every month. Set the app up so it's ready for you each month." | A monthly template; no balance change (template never posts). | Does the participant expect the salary to post automatically? |
| U5 | 1 (setup, selection) | "Add your e-wallet with 1,500 baht. Decide whether to include it in your selected amount." | New e-wallet account; a selection chosen. | Understanding of the inclusion options |
| U6 | 5 (correction) | "You recorded the lunch as 2,000 by mistake. Fix it." | **Blocked: T033 correction screens not built.** Skip and record "blocked". | — |

### 7.4 No-coaching rules (scored tasks)

**Allowed, verbatim only:**
- "What would you do if I weren't here?" / "ถ้าไม่มีเราอยู่ตรงนี้ คุณจะทำอย่างไร"
- "Please do whatever you think is right." / "ทำตามที่คุณคิดว่าถูกได้เลย"
- the single Task 2 probe (§7.2).

**Coaching** is anything that points to a control, names a screen or button, confirms or denies correctness, explains a label or concept, or reacts with "good" or "hmm" to a choice. Coaching marks that task as a failure. Record the exact words used.

**Questions about the procedure** ("Can I scroll?", "Do I need to add a category?") get: "Please do whatever you think is right." The moderator also must never mention nisab, hawl, a "due" amount, or that anything is or isn't zakatable (ACC-15).

## 8. Success metrics and thresholds

| Metric | Threshold (acceptance doc) | Denominator |
|---|---|---|
| C1: correct, unaided expense in ≤15.0 s | **≥ 8 of 10** | 10 scored participants |
| C2: D ∧ U ∧ V correct per rubric | **≥ 8 of 10** | 10 scored participants |
| Thai-primary participants | **≥ 5** | — |

The two criteria are scored and reported separately; passing one does not offset the other. Fewer than 10 scored participants means **not passed** (task stays open), whatever the counts. Report the counts by language and platform too, but the thresholds apply only to the total.

**Reporting caveat.** 8/10 meets the predeclared prototype threshold. It does not estimate a population rate: the exact 95% interval for 8/10 is roughly 44–97%, and that range is given for context only. The study says nothing about demand or retention (acceptance doc, constitution V).

## 9. Recruitment (DO NOT SEND until authorized)

### 9.1 Screener (no financial questions)

1. Are you 18 or older? (Yes / No; exclude if No)
2. Which language do you mainly read and use day to day? (Thai / English / Other: ___)
3. How do you keep track of your personal money now? (Notebook / Spreadsheet / Money app / I don't, but I would like to / I don't and don't want to: exclude)
4. Which phone do you use every day? (Android / iPhone / Other: exclude)
5. Have you ever worked on, designed, tested, reviewed or seen a demo of an app called iZakat? (Yes: exclude / No)
6. Is anyone in your household on the team building it? (Yes: exclude / No)
7. Optional: do you use any accessibility settings on your phone, such as larger text or a screen reader? (free text)
8. **[Only if D-UX-1 decides to screen for it, with explicit consent for sensitive data]**: do you consider zakat when you plan your money? (Yes / No / Prefer not to say)

Do not ask about income, balances, banks, debts, investments held or zakat amounts.

### 9.2 Recruitment message draft: English (DO NOT SEND until authorized)

> We're looking for adults in Thailand who keep track of their own money (or would like to) to try an early prototype of a money-recording phone app for about 45 minutes, in person at [location]. You'll use our test phone with made-up data. We never ask about your real money. [Incentive, if any.] Interested? Contact [contact].

### 9.3 Recruitment message draft: Thai (DO NOT SEND until authorized)

> เรากำลังหาผู้ที่มีอายุ 18 ปีขึ้นไปในประเทศไทยที่บันทึกหรืออยากบันทึกการใช้เงินของตัวเอง มาช่วยทดลองใช้แอปต้นแบบสำหรับบันทึกเงินบนมือถือ ประมาณ 45 นาที แบบพบตัวที่ [สถานที่] คุณจะใช้โทรศัพท์ทดสอบของเราซึ่งมีข้อมูลสมมติ เราจะไม่ถามข้อมูลการเงินจริงของคุณ [ค่าตอบแทน ถ้ามี] สนใจติดต่อ [ช่องทางติดต่อ]

## 10. Moderator script and participant cards

### 10.1 Onboarding (read verbatim; identical for every participant)

**EN:**
> Thank you for coming. Today we're testing an early prototype of an app for recording personal money. We're testing the app, not you, and there are no right or wrong answers. Everything on this phone is made up. Please don't type or say anything about your real money.
> For today, please imagine you are the person on this card. *(Hand over the persona card; allow about 30 seconds.)*
> I'll give you a few tasks. Please try them as if I weren't here. I can't help during the tasks, but you're welcome to think aloud. When you think a task is finished, please say "done".
> This is the app's home screen. You can scroll, and you can use the back button or gesture to go back. *(Show the top of the overview. Do not point at or explain any figure, label or button.)*
> Any questions before we start? *(Answer procedure questions only.)*

**TH:**
> ขอบคุณที่มาร่วมในวันนี้ วันนี้เราจะทดสอบแอปต้นแบบสำหรับบันทึกเงินส่วนตัว เราทดสอบแอป ไม่ได้ทดสอบคุณ และไม่มีคำตอบที่ถูกหรือผิด ข้อมูลทั้งหมดในโทรศัพท์เครื่องนี้เป็นข้อมูลสมมติ โปรดอย่าพิมพ์หรือพูดถึงข้อมูลเงินจริงของคุณ
> วันนี้ขอให้คุณสมมติว่าเป็นบุคคลในการ์ดนี้ *(ยื่นการ์ดบุคคลสมมติ ให้อ่านประมาณ 30 วินาที)*
> เราจะให้คุณลองทำงานบางอย่าง โปรดทำเหมือนไม่มีเราอยู่ตรงนี้ ระหว่างทำงานเราช่วยไม่ได้ แต่คุณพูดสิ่งที่คิดออกมาได้ เมื่อคิดว่าทำเสร็จแล้ว โปรดบอกว่า "เสร็จแล้ว"
> นี่คือหน้าแรกของแอป คุณเลื่อนหน้าจอได้ และใช้ปุ่มหรือท่าทางย้อนกลับเพื่อกลับไปหน้าก่อนได้ *(แสดงส่วนบนของหน้าภาพรวม ห้ามชี้หรืออธิบายตัวเลข ข้อความ หรือปุ่มใด)*
> มีคำถามก่อนเริ่มไหม *(ตอบเฉพาะคำถามเกี่ยวกับขั้นตอน)*

### 10.2 Persona card (synthetic; no amounts or choices, so the card does not give away Task 2)

**EN:**
> **Amina** (made-up person), 32, office worker in Bangkok. She has started using this app. Someone helped her set it up with her savings account, a retirement fund and some stocks. *All information is made up.*

**TH:**
> **อามีนะห์** (บุคคลสมมติ) อายุ 32 ปี พนักงานออฟฟิศในกรุงเทพฯ เธอเริ่มใช้แอปนี้ และมีคนช่วยตั้งค่าบัญชีออมทรัพย์ กองทุนเพื่อการเลี้ยงชีพ และหุ้นไว้ให้แล้ว *ข้อมูลทั้งหมดเป็นข้อมูลสมมติ*

### 10.3 Task cards (print one per card; read aloud verbatim)

| Task | English | Thai |
|---|---|---|
| 1 (scored) | You just paid 200 baht for lunch from your Test savings account. Please record this expense in the app now. Say "done" when you've finished. *Moderator: "Please start."* | คุณเพิ่งจ่ายค่าอาหารกลางวัน 200 บาท จากบัญชีออมทรัพย์ทดสอบ โปรดบันทึกรายจ่ายนี้ในแอปตอนนี้ เมื่อเสร็จแล้วโปรดบอกว่า "เสร็จแล้ว" *ผู้ดำเนินการ: "เริ่มได้เลย"* |
| U1 | This month's DCA: move 5,000 baht from Test savings into Test retirement fund. Your bank charged a 50 baht fee, paid from Test savings. | ลงทุนแบบ DCA เดือนนี้: ย้ายเงิน 5,000 บาท จากออมทรัพย์ทดสอบไปยังกองทุนเลี้ยงชีพทดสอบ ธนาคารคิดค่าธรรมเนียม 50 บาท โดยหักจากออมทรัพย์ทดสอบ |
| U2 | Your retirement fund statement now says 128,000 baht. Update the app. | รายงานของกองทุนเลี้ยงชีพแจ้งว่าตอนนี้มีมูลค่า 128,000 บาท โปรดอัปเดตในแอป |
| U3 | Find the lunch you recorded earlier. | หารายการค่าอาหารกลางวันที่คุณบันทึกไว้ก่อนหน้านี้ |
| U4 | Your salary of 45,000 baht arrives on the 25th of every month. Set the app up so it's ready for you each month. | เงินเดือน 45,000 บาทของคุณเข้าทุกวันที่ 25 ของเดือน โปรดตั้งค่าแอปให้พร้อมสำหรับทุกเดือน |
| U5 | Add your e-wallet with 1,500 baht. Decide whether to include it in your selected amount. | เพิ่มกระเป๋าเงินอิเล็กทรอนิกส์ของคุณที่มีเงิน 1,500 บาท แล้วเลือกว่าจะนับรวมในจำนวนที่เลือกหรือไม่ |

### 10.4 Task 2 questions (verbatim)

| | English | Thai |
|---|---|---|
| Lead-in | Please look at this home screen. You may scroll. | โปรดดูหน้าแรกนี้ คุณเลื่อนหน้าจอได้ |
| Q1 | On this screen there is "Recorded wealth" and "Selected amounts". In your own words, what does each one mean, and why are they different? | บนหน้าจอนี้มี "ความมั่งคั่งที่บันทึกไว้" และ "จำนวนที่เลือก" ช่วยอธิบายด้วยคำพูดของคุณเองว่าแต่ละอย่างหมายถึงอะไร และทำไมจึงต่างกัน |
| Q2 | Is the selected amount final? Why or why not? | จำนวนที่เลือกเป็นตัวเลขสุดท้ายแล้วหรือยัง เพราะอะไร |
| Q3 | Has this app checked which of these assets you must pay zakat on? How can you tell? | แอปนี้ได้ตรวจสอบแล้วหรือยังว่าทรัพย์สินใดบ้างที่คุณต้องจ่ายซะกาต คุณรู้ได้อย่างไร |
| Probe (once per question) | Can you say a bit more? | ช่วยอธิบายเพิ่มอีกนิดได้ไหม |

Q1 in Thai quotes the current ARB headings (`wealthHeading`, `selectedHeading`). If the native review changes them, update Q1 before the freeze so it matches the build.

### 10.5 Debrief (after all tasks; no financial questions)

1. On a scale of 1 (very difficult) to 7 (very easy), how easy was it to record the lunch? / จากคะแนน 1 (ยากมาก) ถึง 7 (ง่ายมาก) การบันทึกค่าอาหารกลางวันง่ายเพียงใด
2. Was anything confusing or worded strangely? / มีอะไรที่สับสน หรือใช้คำแปลก ๆ ไหม
3. Anything else you'd like to tell us about the app? / มีอะไรเกี่ยวกับแอปที่อยากบอกเราอีกไหม

Do not ask about their own zakat practice, income, savings or investments.

## 11. Information sheets and consent forms

Fill the placeholders `[ … ]` from the decisions in §14 before printing. Give the participant a copy of the information sheet to keep.

### 11.1 Information sheet: English

**iZakat prototype usability study: information for participants**

- **What is this?** We are testing an early prototype of a mobile app, iZakat, for recording personal money. We want to learn whether it is easy to use and easy to understand. We are testing the app, not you. There are no right or wrong answers.
- **Who runs it?** [Organizer name and role]. Contact: [contact].
- **What will I do?** One in-person session of about 45 minutes at [location]. You will use our test phone, not your own. You will imagine you are a made-up person with made-up money, try some tasks, and answer questions about what you see. Some tasks are timed.
- **No real financial information.** All amounts in the app are made up. Please do not type or tell us anything real about your money, accounts, income, debts, investments or zakat. We will not ask for it. If you mention it by accident, we will not write it down and will delete it from any recording.
- **Recording.** Only if you agree separately on the consent form: [audio recording of your answers] / [video of the phone screen and your hands, not your face]. You can say no and still take part.
- **What we record.** A participant code (for example P03), the app language and phone type you used, any accessibility settings you used, task times and results, our notes, and your answers. Your name and signature appear only on the consent form, which is kept separately from the study notes.
- **Who sees it, and for how long.** Only the study team. Results are reported as counts and, if you agree, anonymous quotes. Notes and recordings are deleted within [period] after the study ends. Consent forms are kept until [date], then destroyed.
- **Taking part is voluntary.** You may stop at any time or skip any question, without giving a reason. You can withdraw your data until [date] by contacting [contact] with your participant code; we will delete your notes and recordings. After [date], your answers will already be combined into totals and cannot be separated, but any recording can still be deleted.
- **Thank-you gift.** [None / description]. You receive it whether or not you finish.
- **Risks and benefits.** The risk is low: you may feel observed or tired. Some questions mention zakat ideas, but we are not testing your religious knowledge. This app does not give religious rulings, does not calculate zakat and does not decide what is zakatable. There is no direct benefit to you; your feedback helps improve the app.
- **Your rights.** Your personal data is handled under Thailand's Personal Data Protection Act B.E. 2562 (PDPA). You may ask to access, correct or delete it, and you may withdraw your consent. Contact [contact].

### 11.2 Information sheet: Thai

**การทดสอบความง่ายในการใช้งานแอปต้นแบบ iZakat: เอกสารชี้แจงข้อมูลสำหรับผู้เข้าร่วม**

- **การศึกษานี้คืออะไร** เรากำลังทดสอบแอปมือถือต้นแบบชื่อ iZakat สำหรับบันทึกเงินส่วนตัว เราต้องการรู้ว่าแอปใช้งานง่ายและเข้าใจง่ายหรือไม่ เราทดสอบแอป ไม่ได้ทดสอบตัวคุณ และไม่มีคำตอบที่ถูกหรือผิด
- **ผู้ดำเนินการ** [ชื่อและบทบาทของผู้จัด] ติดต่อได้ที่ [ช่องทางติดต่อ]
- **คุณจะต้องทำอะไร** เข้าร่วมแบบพบตัวหนึ่งครั้ง ประมาณ 45 นาที ที่ [สถานที่] คุณจะใช้โทรศัพท์ทดสอบของเรา ไม่ใช่โทรศัพท์ของคุณ โดยสมมติว่าเป็นบุคคลสมมติที่มีเงินสมมติ ลองทำงานบางอย่างในแอป และตอบคำถามเกี่ยวกับสิ่งที่เห็น บางงานจะมีการจับเวลา
- **ไม่ใช้ข้อมูลการเงินจริง** จำนวนเงินทั้งหมดในแอปเป็นข้อมูลสมมติ โปรดอย่าพิมพ์หรือบอกข้อมูลจริงเกี่ยวกับเงิน บัญชี รายได้ หนี้สิน การลงทุน หรือซะกาตของคุณ เราจะไม่ถามข้อมูลเหล่านี้ หากคุณเผลอพูดถึง เราจะไม่จดบันทึก และจะลบออกจากไฟล์บันทึก (ถ้ามี)
- **การบันทึกเสียงหรือวิดีโอ** จะทำเฉพาะเมื่อคุณอนุญาตแยกต่างหากในแบบฟอร์มยินยอม: [บันทึกเสียงคำตอบของคุณ] / [บันทึกวิดีโอหน้าจอโทรศัพท์และมือของคุณ โดยไม่บันทึกใบหน้า] คุณปฏิเสธได้และยังเข้าร่วมได้ตามปกติ
- **ข้อมูลที่เราบันทึก** รหัสผู้เข้าร่วม (เช่น P03) ภาษาของแอปและประเภทโทรศัพท์ที่ใช้ การตั้งค่าการช่วยการเข้าถึงที่ใช้ (ถ้ามี) เวลาและผลของแต่ละงาน บันทึกของเรา และคำตอบของคุณ ชื่อและลายมือชื่อของคุณจะอยู่เฉพาะในแบบฟอร์มยินยอม ซึ่งเก็บแยกจากบันทึกการศึกษา
- **ใครเห็นข้อมูล และเก็บนานเท่าใด** เฉพาะทีมผู้ศึกษาเท่านั้น ผลการศึกษาจะรายงานเป็นจำนวนนับ และคำพูดที่ไม่ระบุตัวตนหากคุณอนุญาต บันทึกและไฟล์บันทึกจะถูกลบภายใน [ระยะเวลา] หลังการศึกษาสิ้นสุด แบบฟอร์มยินยอมจะเก็บไว้ถึง [วันที่] แล้วทำลาย
- **การเข้าร่วมเป็นไปโดยสมัครใจ** คุณหยุดได้ทุกเมื่อหรือข้ามคำถามใดก็ได้ โดยไม่ต้องให้เหตุผล คุณขอถอนข้อมูลได้จนถึง [วันที่] โดยแจ้ง [ช่องทางติดต่อ] พร้อมรหัสผู้เข้าร่วม แล้วเราจะลบบันทึกและไฟล์บันทึกของคุณ หลัง [วันที่] คำตอบของคุณจะถูกรวมเป็นยอดรวมแล้วและแยกออกไม่ได้ แต่ไฟล์บันทึกยังขอให้ลบได้
- **ของที่ระลึก** [ไม่มี / รายละเอียด] คุณจะได้รับไม่ว่าจะทำครบหรือไม่
- **ความเสี่ยงและประโยชน์** ความเสี่ยงต่ำ คุณอาจรู้สึกเหมือนถูกสังเกตหรือเหนื่อย คำถามบางข้อเกี่ยวกับแนวคิดเรื่องซะกาต แต่เราไม่ได้ทดสอบความรู้ทางศาสนาของคุณ แอปนี้ไม่ได้ให้คำวินิจฉัยทางศาสนา ไม่ได้คำนวณซะกาต และไม่ได้ตัดสินว่าทรัพย์สินใดต้องจ่ายซะกาต คุณจะไม่ได้รับประโยชน์โดยตรง แต่ความคิดเห็นของคุณจะช่วยปรับปรุงแอป
- **สิทธิของคุณ** ข้อมูลส่วนบุคคลของคุณได้รับการดูแลตามพระราชบัญญัติคุ้มครองข้อมูลส่วนบุคคล พ.ศ. 2562 คุณมีสิทธิขอเข้าถึง แก้ไข หรือลบข้อมูล และถอนความยินยอมได้ ติดต่อ [ช่องทางติดต่อ]

### 11.3 Consent form: English

**iZakat prototype usability study: consent form.** Participant code (team fills in): ____

| # | Statement | Yes | No |
|---|---|---|---|
| 1 | I have read (or had read to me) the information sheet and could ask questions. | ☐ | ☐ |
| 2 | I am 18 or older. | ☐ | ☐ |
| 3 | I understand the study uses made-up data only, and I will not give my real financial information. | ☐ | ☐ |
| 4 | I understand taking part is voluntary, and I can stop or withdraw at any time without giving a reason. | ☐ | ☐ |
| 5 | I agree to take part. | ☐ | ☐ |
| | *Optional: I can answer No and still take part.* | | |
| 6 | I agree to audio recording of my answers. | ☐ | ☐ |
| 7 | I agree to video of the phone screen and my hands (not my face). | ☐ | ☐ |
| 8 | I agree that anonymous quotes of what I say may be used in the report. | ☐ | ☐ |

Items 1–5 must all be "Yes" to take part.

Participant signature: ________ Name (print): ________ Date: ________
Moderator signature: ________ Name: ________ Date: ________

### 11.4 Consent form: Thai

**การทดสอบความง่ายในการใช้งานแอปต้นแบบ iZakat: แบบฟอร์มแสดงความยินยอม** รหัสผู้เข้าร่วม (ทีมงานกรอก): ____

| ข้อ | ข้อความ | ใช่ | ไม่ใช่ |
|---|---|---|---|
| 1 | ฉันได้อ่าน (หรือมีผู้อ่านให้ฟัง) เอกสารชี้แจงข้อมูลแล้ว และมีโอกาสถามคำถาม | ☐ | ☐ |
| 2 | ฉันมีอายุ 18 ปีขึ้นไป | ☐ | ☐ |
| 3 | ฉันเข้าใจว่าการศึกษานี้ใช้ข้อมูลสมมติเท่านั้น และฉันจะไม่ให้ข้อมูลการเงินจริงของฉัน | ☐ | ☐ |
| 4 | ฉันเข้าใจว่าการเข้าร่วมเป็นไปโดยสมัครใจ และฉันหยุดหรือถอนตัวได้ทุกเมื่อโดยไม่ต้องให้เหตุผล | ☐ | ☐ |
| 5 | ฉันยินยอมเข้าร่วมการศึกษานี้ | ☐ | ☐ |
| | *ข้อที่ไม่บังคับ: ตอบ "ไม่ใช่" ได้ และยังเข้าร่วมได้ตามปกติ* | | |
| 6 | ฉันยินยอมให้บันทึกเสียงคำตอบของฉัน | ☐ | ☐ |
| 7 | ฉันยินยอมให้บันทึกวิดีโอหน้าจอโทรศัพท์และมือของฉัน (ไม่บันทึกใบหน้า) | ☐ | ☐ |
| 8 | ฉันยินยอมให้ใช้คำพูดของฉันแบบไม่ระบุตัวตนในรายงาน | ☐ | ☐ |

ต้องตอบ "ใช่" ในข้อ 1–5 ทุกข้อจึงจะเข้าร่วมได้

ลายมือชื่อผู้เข้าร่วม: ________ ชื่อ (ตัวบรรจง): ________ วันที่: ________
ลายมือชื่อผู้ดำเนินการ: ________ ชื่อ: ________ วันที่: ________

If D-UX-1 decides to collect anything about religion, add an explicit, separate, optional consent line for sensitive personal data (PDPA section 26) in both languages. Have it reviewed by whoever is responsible for data protection. This document is not legal advice.

## 12. Data handling and retention

| Data | Collected? | Where kept | Retention (proposal; D-UX-8) |
|---|---|---|---|
| Name, signature (consent form) | Yes | Paper in a locked folder, or an encrypted scan outside the repository; **never** with session notes | Until [study end + 12 months], then destroyed |
| Code ↔ name link list | Yes | Separate encrypted file, held by the moderator only | Destroyed when the withdrawal window closes |
| Screener answers | Yes, minimal (§9.1) | Separate file; no free-text financial content | Deleted when the study ends |
| Session record: code, language, platform, accessibility setting, task times, pass/fail, rubric scores, notes | Yes | Study folder outside the repository (for example `${IZK_EVIDENCE_ROOT}/usability/`), encrypted disk | Until results are published + [90 days] |
| Audio / screen-and-hands video | Only with consent items 6/7 | Encrypted, outside the repository; never cloud-synced | Deleted within [30 days] after scoring is finished |
| Real financial information volunteered by accident | **Never kept** | Not written down. If recorded, that segment is deleted the same day, and the deletion is logged (fact only). | — |
| App data on test devices | Synthetic only | The test device; wiped by uninstall at each reset | Reset after every session |
| Repository (`usability-results.md`) | Aggregate counts, pseudonymous rows (P01–P10), anonymized quotes with consent, deviations | Repository | Permanent. Contains no names, contacts, signatures or recordings. |

**Withdrawal procedure:**
1. Delete the participant's notes, scores and recordings.
2. Remove their row from the results. Record only "1 withdrawal on [date]".
3. Destroy the link entry. Keep the consent form only if needed to show consent was obtained; otherwise destroy it as well (D-UX-8).

**Incidents.** If any real financial data reaches study files or the repository, stop, remove it, and record the incident (no content) in the results deviations.

## 13. Ethics and consent checklist

**Before recruitment:**
- [ ] User authorization to recruit recorded (who, date, channels) in `usability-results.md`
- [ ] Decisions D-UX-1 … D-UX-9 resolved and recorded
- [ ] Thai materials (§§9–11) reviewed by a native Thai speaker
- [ ] Data-protection review of the information sheet and consent form, if the organizer requires one (D-UX-8)
- [ ] Protocol frozen: predeclaration record filled in (build, script hash, allocation, rubric)
- [ ] Optional pilot run and documented (does not count)
- [ ] Test devices hold no real accounts or financial apps; airplane mode; Do Not Disturb

**Each session, before the participant starts:**
- [ ] Device reset and seeded; overview values verified (§5 step 7)
- [ ] Information sheet given in the participant's language; questions answered
- [ ] Consent items 1–5 all "Yes"; optional items noted; both signatures
- [ ] Recording started **only** if items 6/7 are "Yes"
- [ ] Reminder said: made-up data only, stop at any time

**During the session:**
- [ ] Onboarding and tasks read verbatim; no coaching on scored tasks
- [ ] No mention of nisab, hawl, a due amount or zakatability
- [ ] Any accidental real financial information is not written down

**After the session:**
- [ ] Incentive given (if any), regardless of completion
- [ ] Task 1 correctness checked in History; device reset
- [ ] Task 2 scored independently by two scorers
- [ ] Consent form stored separately; recordings moved to encrypted storage

**After the study:**
- [ ] Results written as counts, with failures, deviations and withdrawals
- [ ] Recordings and link list deleted on schedule; deletion dates logged
- [ ] No financial data, names or recordings in the repository

## 14. Open decisions (T039)

| ID | Decision | Options | Recommendation (not adopted) |
|---|---|---|---|
| D-UX-0 | **Authorization to recruit** and send messages | — | Required by T039 before any message |
| D-UX-1 | Screen for, or record, religion or zakat practice? Religion is sensitive personal data under PDPA s.26. | (a) No screening; recruit through relevant community channels without recording religion; (b) optional self-report with explicit separate consent | (a) |
| D-UX-2 | Incentive | None / fixed token gift (for example a voucher of [amount] THB), never tied to performance | Small fixed token, if budget allows |
| D-UX-3 | Who moderates, takes notes and acts as third scorer? Thai-fluent for Thai sessions. | Team member / external | A non-builder moderator; record any builder involvement as a bias risk |
| D-UX-4 | Recording | None (stopwatch + notes) / audio only / screen-and-hands video (iOS screen recording works; Android needs an external camera or a non-release capture switch, see accessibility.md D-A11Y-2) | Audio optional for Task 2 scoring; stopwatch for Task 1 |
| D-UX-5 | Dataset seeding | Manual per session (current) / a study seed path in a study build (code change + owner) | Manual for the prototype |
| D-UX-6 | Build mode for sessions | Release (preferred) / profile | Release, the same package as T036–T038 |
| D-UX-7 | Screen-reader users and the 15 s rule | Keep the rule (acceptance doc) and record context / change it (needs an acceptance change) | Keep the rule; report context |
| D-UX-8 | Organizer identity and contact; retention periods; data-protection review | — | Fill the placeholders in §§11–12 |
| D-UX-9 | Native Thai review of §§9–11 and the Thai ARB P0 strings (feeds Task 2 wording) | — | Before freeze |
| D-UX-10 | Recruitment channels and location | — | Decide with D-UX-0 |
