# JaiZakat — Mobile Product Requirements Document

- **Version:** 1.5 — Personal gold bars and Ar-Rahnu
- **Updated:** 2026-12-24
- **Name:** JaiZakat (Thai จ่ายซะกาต). Renamed from iZakat on 2026-12-24 because izakat.com belongs to Zakat Melaka, an official Malaysian zakat body; Android applicationId `com.jaizakat.app`.
- **Platforms:** Android first, then iOS
- **Initial market:** Thailand
- **Languages:** Thai and English
- **Initial pricing:** Everything free for now; no advertisements; monetization deferred
- **Assessment scope:** User-selected personal money, investments and physical gold bars, including bars pledged under Ar-Rahnu, valued in THB; calculation rulings follow the owner-cited Shafi’i policy (§3)

This revision supersedes the cash-only scope of version 1.0 and the earlier web/server-account PRD. It defines the intended mobile product, not the current implementation or a claim of production readiness. The root PRD and `izakat-thailand/specs/PRD.md` must remain identical.

## 1. Product Purpose

JaiZakat shows the Zakat status of a person’s money. Day to day it is a MeowJot-style money tracker: bank e-slips are read automatically, entry is a few taps, and spending is organised by category. The app tracks cash, bank and e-wallet balances, investments and personal gold bars, including pledged bars. It compares the selected Zakat base with the gold nisab every day, tracks the Hijri hawl automatically, and shows a provisional Zakat estimate at the anniversary. The estimate needs review and is not a ruling.

Financial records and calculations remain on the user’s phone. Manual entry remains available to everyone. Automatic on-device slip reading is the default daily input on Android; image permission is optional.

**Product promise**

> Track your money like any money app. JaiZakat follows your hawl automatically and shows a provisional Zakat estimate for your review—all on your phone.

### Primary user

A Muslim in Thailand who manages cash, bank accounts, e-wallets, and long-term investments, including monthly DCA and retirement funds, and currently uses a notebook, spreadsheet, or money-tracking app.

### Core problems

1. **During the hawl:** recording income and spending is burdensome; changing balances and nisab make it difficult to establish and maintain a reliable Hijri timeline.
2. **At the anniversary:** the user still has to gather current balances, decide what to include, and calculate the estimated amount to pay.

Supporting needs include quick transaction entry, clear transfers, balance reconciliation, control over inclusion and dates, and privacy without uploading financial records.

### Product direction and responsibility

- The interaction should feel like MeowJot (meowjot.com): automatic e-slip reading, calculator-keypad entry, icon categories, budgets, streaks, and monthly summaries. MeowJot is the daily-use experience reference; the selected features are listed in §2 and §2A. It is not a copy target for branding, art, or wording.
- Users choose the accounts and amounts used in planning. No ticker lookup, investment suitability screening, Shariah certification, or verification that an asset is zakatable is required to record it.
- The app handles bookkeeping, arithmetic, dated nisab data, reminders, and explanations under its supported policy. It must label estimates **“Based on the assets and amounts you selected.”**
- User selection is not a religious ruling. Future withdrawability, long-term intent, or a Shariah-labelled fund does not cause automatic inclusion or exclusion.
- User-controlled inputs do not authorize arbitrary automated rules. Nisab, hawl transitions, receipt treatment, and the calculation rate remain versioned and reviewed.
- The long-term vision serves both individuals and businesses. Personal tracking is the first delivery scope; future business support must preserve it rather than replace it.

The founder’s workflow establishes a concrete individual need. Demand, sustained recording habits, and willingness to adopt remain hypotheses to validate. On-device processing is a privacy requirement, not proof that every user will feel comfortable.

## 2. Scope and Priorities

### Required for the first production release

- User-managed personal cash, bank accounts, and spendable fiat e-wallet balances.
- User-managed investment accounts or holdings, including stocks, ETFs, mutual funds, and retirement funds, recorded as monetary values.
- Physical gold bars held as personal savings (ทองคำแท่ง), including gold pledged as collateral under Ar-Rahnu (จำนำทอง). Track the gold once and show financing separately (FR-12).
- Explicit Zakat inclusion choices: full recorded balance, a user-specified amount, excluded, or undecided. No account is silently classified.
- Guided onboarding and an unknown-start-date workflow.
- Quick manual spending, income, transfer, and balance entry using Spending / Income / Transfer tabs, a calculator keypad, an icon category grid, tags, notes, reusable entry details, and recurring-entry templates.
- Automatic categorization from known merchants and the user’s previous choices; the user can correct it.
- Home screen: total money and hawl status at the top, then a day-by-day timeline of records (§2A).
- Separate total recorded wealth and selected Zakat base; daily comparison with the 85 g gold nisab and an automatic, auditable Hijri hawl history.
- Automatic daily gold-price download for the nisab benchmark and compatible bar valuations (FR-06).
- On-device image-slip extraction, validated auto-import into the normal transaction list, and pending review for ambiguous entries.
- Automatic slip reading when the app opens, on by default, with a setting to ask before each scan (FR-07); no unattended background OCR.
- Budgets by category or tag with alerts; monthly, quarterly, and yearly summaries; month-over-month charts; filters by bank, category, and tag (FR-11).
- Daily recording streak and a home-screen widget (FR-11).
- Credit-card statement import; card balances tracked as debts, shown separately and not deducted from the Zakat base (FR-11).
- Optional Supabase anonymous identity and email-code upgrade; default device app lock.
- Local reminders, including Zakat-due notifications 30 days and 7 days before the anniversary and on the day itself.
- Explainable Zakat amounts at the anniversary and manually recorded payments.
- Encrypted backup export and restoration.
- Thai and English interfaces.
- Offline financial recordkeeping and on-device calculations.

### Excluded from the first release

- Jewellery (including personal adornment), coins, digital gold, gold trading inventory and silver holdings. A pledge alone does not bring an excluded asset into scope.
- Cryptoassets, business assets, property, agricultural assets, livestock, and receivables.
- Foreign-currency accounts and holdings; the first release is THB only.
- Paid tiers, subscriptions, store billing, and scan allowances; everything is free until monetization is decided.
- Automated investment identification, broker connections, live security prices, portfolio advice, fund-asset look-through, and investment eligibility or Shariah screening.
- Tax reporting, RMF withdrawal advice, and automated purification calculations.
- Zakat al-Fitr, recipient assessment, charity distribution, or payment processing.
- Payroll income-zakat schemes.
- Bank login, account aggregation, or banking credentials.
- Multiple jurisprudence profiles.
- Family accounts and shared financial records.
- App-managed cloud storage, synchronization, or remote financial processing.
- Advertising, annual subscriptions, Lago integration, and paid restrictions on manual tracking, manual OCR, or encrypted backup/restore.

Unsupported asset classes must be described as **outside this assessment**, never as necessarily exempt from Zakat. The nisab benchmark is reference data. Only user-recorded holdings contribute to wealth. Do not provide an unrestricted “other assets” category that bypasses the supported account types.

Users may leave a supported account out of their selected assessment while retaining it in their ledger. Reports must distinguish this user choice from unsupported assets. Investment support means user-entered values and selection; it does not imply that the app determines a fund’s eligible portion.

Salary, gifts, and sale proceeds may be recorded as money held; their contribution to the assessment follows the account’s explicit selection and the approved policy. The app does not assess gross salary as a separate Zakat category. Money received from an unsupported asset does not bring the underlying asset into scope. Sale proceeds from a tracked investment remain a transfer under FR-02, not a second income entry.

### Later releases

- Business profiles alongside personal profiles, after a separate requirements and policy review covering business ownership, accounts, inventory, receivables, liabilities, permissions, and reporting. Do not reuse personal rules as business rules or combine company balances with an individual’s assessment by default.
- Optional end-to-end encrypted cloud backup, possibly as a paid feature.
- Malaysia and Indonesia, subject to separate policy and localization review.
- Additional supported slip formats and import methods.
- Monetization (for example a monthly Pro plan), decided separately. Manual tracking, slip reading, hawl tracking, and encrypted backup/restore must stay free.

Any later paid backup must not alter the ability to use core tracking locally.

### Android-first product decision (2026-11-08)

The approved next milestone is specified in `izakat-thailand/specs/006-android-slip-automation/spec.md` (feature 006). This revision replaces earlier requirements for identity-free/no-network builds and per-slip confirmation of every OCR result. Financial processing stays local; identity network exceptions do not authorize financial synchronization. Older feature 002–005 documents remain implementation/evidence history and require reconciliation before reuse. Feature 006 was amended on 2026-11-17 to match the decision below (automatic reading by default; no Pro or billing).

### Daily-use product decision (2026-11-17)

After comparing the built prototype with MeowJot, the owner decided:

| Topic | Decision |
|---|---|
| Identity | Zakat status of personal money plus a MeowJot-style money tracker with automatic hawl |
| Home | Total money and hawl status at the top, then the day-by-day record timeline |
| Slip reading | Automatic on app open by default; a setting can require confirmation before each scan |
| Balances | Opening balance entered once per account; afterwards slips and manual entries keep it current. No periodic reconciliation check-in; the user may edit a balance at any time |
| Stocks and funds | Value typed by the user; no price feed |
| Gold price | Downloaded automatically for the nisab |
| Nisab | 85 g gold |
| Below nisab during hawl | Hawl resets automatically; a new hawl starts when the total returns to nisab; the user is told why |
| Hawl start at setup | Ask for the date of the last Zakat payout; if none, hawl starts on the setup date (if above nisab) |
| Debts and credit cards | Shown separately; not deducted from the Zakat base |
| Zakat due | Notification on the anniversary with reminders 30 and 7 days before |
| MeowJot features in scope | Calculator keypad, icon categories, auto-categorize, tags, budgets, reports, streak, widget, credit-card statements |
| Pricing | Everything free for now |
| Currency | THB only |
| Disclaimers | Explained once during onboarding plus one short line on the Zakat screen; no banners on other screens |
| Platform | Android first with gallery e-slip reading; iOS later |
| Islamic date (2026-11-18) | Download Hijri dates from a public global API (first candidate: Aladhan); the user can shift the calendar by −2 to +2 days to match สำนักจุฬาราชมนตรี or their local mosque, in a simple one-screen setting (FR-05) |

Where earlier text conflicts with this table, the table wins for the 2026-11-17 daily-use decisions. The 2026-12-24 expansion adds gold bars and Ar-Rahnu under §3 and FR-12. It supersedes earlier exclusions of physical bars. The existing policy `provisional-2026.1` does not assess gold holdings.

## 2A. Daily-Use Experience

**Home.** The top card shows total money and hawl status. Show gold separately from spendable cash and identify the selected base used for comparison. Examples for supported cases include “Above nisab · Day 212 of 354 · Zakat due 3 Ramadan 1448 (≈ 12,400 THB)”, or “Below nisab · 41,000 THB to go”. Below it, a day-by-day timeline lists records with daily totals. A floating **Add record** button opens entry; its secondary action opens credit-card statement import. A bank/card filter shows records per account with the institution’s name and icon.

**Entry.** Spending / Income / Transfer tabs; a calculator keypad (+ − × ÷ %, paste); date defaulting to today; an icon category grid with tags; an optional note. The last used account is preselected.

**Slip reading.** When the app opens, new e-slips are read on-device with a small “Reading N new slips” status while the user keeps using the app (FR-07).

**Navigation.** A small number of tabs (for example Home, Zakat, Me). Zakat details, history, reports, budgets, accounts, and settings are reachable within two taps.

**Disclaimers.** Onboarding explains once that results follow the app’s Shafi’i policy and that the user selects which accounts count. The Zakat screen keeps one short line (for example “Estimate under the app’s Shafi’i policy · consult a scholar if unsure”). Other screens carry no prototype or policy banners.

## 3. Religious Policy and Calculation Governance

The PRD defines required behavior but does not constitute approval of religious rules.

Before production calculations are enabled, every ruling in a versioned policy must be approved with references and worked examples. The reference authority is Imam al-Nawawi’s *al-Majmūʿ Sharḥ al-Muhadhdhab*: a ruling counts as approved once the owner records an al-Majmūʿ citation (volume and page) for it, marked owner-cited and not independently verified (owner decision 2026-11-14; constitution v4.0.0 §IV). An amount stays illustrative until every ruling it depends on is cited. The policy must cover:

- Nisab benchmark, weight, purity, price source, and valuation frequency.
- Eligible ownership, joint shares, deposits, and wallet balances.
- The boundary between user-declared investment amounts and automated assessment: how those amounts participate in threshold comparisons and hawl history, and when only a planning estimate can be offered. No issuer-by-issuer verification is required by this PRD.
- Beginning and interruption of hawl, including dated changes in ownership or user inclusion choices. Distinguish correction of an earlier mistake from an actual change of ownership; an inclusion toggle alone must not establish a religious interruption or cancel an obligation. Unsupported transitions remain needs review.
- Newly acquired salary, gifts, and other receipts.
- Treatment of withdrawals from mixed funds and transfers between cash and investment holdings, including changes in the selected assessment base.
- Threshold changes caused by benchmark prices or exchange rates.
- Debts, deductions, advance payments, and previous liabilities.
- Hijri calendar convention and date-boundary rules.
- Calculation precision and rounding, including approval of the proposed 2.5% lunar-year baseline and its applicable base.

Owner decisions recorded 2026-11-17, each still needing its al-Majmūʿ citation under the rule above: nisab for money is 85 g of gold valued at the downloaded Thai gold price; any day the selected base is below nisab interrupts the hawl and a new hawl starts when it reaches nisab again; debts, including credit-card balances, are not deducted from the base; the rate is 2.5% at the end of a lunar hawl.

Shafi’i guidance supports restarting the hawl after eligible wealth falls below nisab. Published guidance on newly acquired money requires careful reconciliation before selecting an implementation rule. [Shafi’i continuity guidance](https://islamqa.org/shafii/qibla-shafii/33682/zakat-dont-know-if-wealth-is-above-or-below-nisab/), [Jordan Iftaa on acquired wealth](https://www.aliftaa.jo/research-fatwas/2951).

### Gold and Ar-Rahnu evidence review (2026-12-24)

The owner added personal gold bars and Ar-Rahnu to product scope. The following sources inform the proposed calculation rules. These research references do not count as owner-recorded approvals. Page references below follow the indexed AB Library text or the cited fatwas. Links to the Arabic text use the Dhad transcription, which has different pagination. Confirm the edition and page for each ruling, document any modern application and approve worked cases in a new policy version before enabling it.

- **Gold held for savings.** [Al-Majmūʿ 6:8](https://www.dhadproject.org/books/nawawi-majmu/201) gives the full hawl and one-fortieth (2.5%) rate. [6:19](https://www.dhadproject.org/books/nawawi-majmu/201) uses the pure metal content of alloys. [Jordan Iftaa 4327](https://aliftaa.jo/QuestionPrint.aspx?QuestionId=4327) uses 85 g of 24-karat gold and the price a dealer pays the owner on the due date. Review the Thai buyback quote for that purpose separately from the daily nisab quote (FR-06).
- **Cash and gold together.** [Jordan Iftaa 4324](https://aliftaa.jo/QuestionPrint.aspx?QuestionId=4324) and [Mufti Wilayah, Al-Kafi 1733](https://muftiwp.gov.my/ms/artikel/al-kafi-li-al-fatawi/4534-al-kafi-1732-adakah-nilai-emas-perlu-digabungkan-dengan-nilai-wang-kertas-sehingga-mencukupi-nisab-yang-diwajibkan-) support combining eligible savings gold and cash once for nisab. Al-Majmūʿ 6:8 treats gold and silver separately. Applying the modern paper-money reasoning to THB needs an explicit policy decision. A combined threshold alone does not give every acquisition the same anniversary.
- **Buying bars with cash.** [Al-Majmūʿ 6:60](https://www.dhadproject.org/books/nawawi-majmu/204) restarts the hawl for the described non-trade exchange of gold or silver. [Jordan Iftaa 2670](https://aliftaa.jo/QuestionPrint.aspx?QuestionId=2670) and 4324 continue the hawl of paper money that already reached nisab when used to buy savings gold. Preserve both dates and the source of funds. Resolve this difference explicitly before automating either outcome. Review mixed funding, gifts and sale proceeds separately.
- **Pledge and debt.** [Al-Majmūʿ 5:343](https://www.dhadproject.org/books/nawawi-majmu/188) grounds liability in continuing ownership. [Mufti Wilayah, Irsyad 699](https://www.muftiwp.gov.my/en/artikel/irsyad-fatwa/irsyad-fatwa-umum-cat/5310-irsyad-al-fatwa-siri-ke-699-adakah-dikenakan-zakat-pada-emas-yang-telah-digadai) applies this to pawned gold and cites 5:343 and 5:471. [Jordan Iftaa 3401](https://aliftaa.jo/QuestionPrint.aspx?QuestionId=3401) explains hawl continuity for pledged property. The proposed rule counts eligible bars once while ownership continues, preserves the hawl across pledge and redemption, and makes no deduction for outstanding financing.
- **Payment when access is restricted.** [Al-Majmūʿ 5:335](https://www.dhadproject.org/books/nawawi-majmu/187) calls for prompt payment when able. [5:471, discussion of pledged property](https://www.dhadproject.org/books/nawawi-majmu/198) directs payment from other property when available and discusses collection from the collateral when no other property exists, with a differing view on the creditor’s prior right. [Jordan Iftaa 4330](https://aliftaa.jo/QuestionPrint.aspx?QuestionId=4330) addresses accessible savings gold. If neither other funds nor collateral are accessible, retain the assessment and flag payment timing for qualified review. Never assume an exemption, authorize disposal of collateral or automatically defer until redemption.

Until the applicable rules and evidence are complete, show **Needs review** with the reason, any known subtotal and missing information. Do not issue a definitive due or not-due result, reset the hawl or send a definitive payment reminder based on an unresolved event. Continue bookkeeping and anniversary review reminders.

### Release policy

- No unreviewed assumption may silently become a calculation rule.
- Unsupported automated cases produce an explanation and a needs-review result; they must not block ordinary bookkeeping.
- User-provided investment amounts remain user-declared. Do not present a fund’s full market value, gains alone, or its purchase cost as the correct religious base merely because that value is available.
- A user’s scope choice must not remove warnings about missing values or unreviewed rules, nor turn a planning estimate into a certified obligation.
- A provisional prototype may use clearly labeled fixtures; it must not present them as certified personal obligations.
- Record the policy identifier, each ruling’s al-Majmūʿ citation, approval date, references, and approved test fixtures.
- Rule updates must retain historical versions and explain any revised assessments.
- Later spending must not silently erase an obligation already assessed as due.
- Do not automatically subtract unpaid debts or money earmarked for future necessities. Actual spending and policy-approved deductions are distinct.

## 4. Main User Journeys

### A. Start with known holdings

1. Choose Thai or English.
2. Read the supported-account scope and local-data explanation.
3. Set up the default app lock using device biometrics with device-passcode fallback.
4. Add accounts or holdings with nicknames and opening balances. Investment names and tickers are optional. For gold, enter weight, purity and any existing pledge (FR-12).
5. Choose each account’s Zakat inclusion basis (default: full balance), then see recorded wealth and the selected base’s nisab comparison. Undecided accounts remain visible.
6. Answer “When did you last pay Zakat on this money?” with a date, or “I haven’t / I don’t know”. Do not frame this as paying every Ramadan; hawl is the user’s own lunar year. With no date, the hawl starts on the setup date if the total is at or above nisab.
7. Allow image access for automatic slip reading (optional) and choose reminder preferences.

No verified service account, email address, or phone number is required for free local use. When online, Supabase Auth may create an anonymous identity without uploading financial records; identity/network failure must not block the local ledger. Users may upgrade using an email verification code. All features, including bulk slip scanning, work anonymously. Device biometrics or device passcode protect the local app by default, separately from Supabase sign-in.

### B. Reconstruct an unknown start date

Setup asks only for the last Zakat payout date (Journey A step 6). If the user has none, the hawl starts on the setup date, labelled “started in JaiZakat on <date>”. From the hawl screen the user can later supply an earlier known date, historical balances, or an estimate. The app must:

- Distinguish recorded evidence, user recollection, estimates, and the setup-date default.
- Record a date range when an exact date cannot be established.
- Label a setup-date default as a default, not as evidence of when nisab was first reached.
- Explain what additional information would improve the assessment.
- Label any projected anniversary as provisional while the start date remains uncertain.
- Allow a user-supplied or corrected Hijri/Gregorian start date, with its source, reason, and prior version retained. A manually asserted date must not be labelled system-verified or conceal contradictory records.

### C. Maintain the money history

Users choose an account and enter an amount, transaction type, and date. Category and note are optional. A remembered account/category and reusable template reduce repeat entry. Confirmed entries immediately update the ledger and any supported planning comparison.

Users keep balances right by recording their own money in and out (slips plus manual entries). There is no periodic reconciliation check-in. When the user edits a balance directly, record the difference as a dated reconciliation adjustment (FR-03). Monthly salary updates alone must not be treated as proof of uninterrupted eligibility between updates.

### D. Record monthly DCA and value changes

1. Record a purchase funded from a tracked bank balance as a linked transfer into a tracked investment holding.
2. Record any fee separately; do not label the transferred principal as spending or new income.
3. Update the investment’s current value when the user chooses, retaining a dated valuation adjustment distinct from deposits, withdrawals, and income.
4. Review any effect on the selected Zakat base. The app must not reset hawl solely because a transfer occurred.

If a user tracks both a brokerage total and individual holdings, only one representation may contribute to aggregate wealth. New cash received from outside the tracked accounts remains a receipt subject to the approved policy.

### E. Review the anniversary and record payment

1. Notify the user when the recorded/projected anniversary is reached.
2. Confirm anniversary balances, investment values, gold weights, ownership, pledge status and dated quotes. Highlight stale or missing entries.
3. Present each account’s recorded value, selected contribution, exclusions, and unresolved items.
4. Show the selected base, applicable nisab, reviewed rate, formula, and estimated amount. An anniversary alone does not prove liability; missing continuity or unresolved policy stays visible.
5. Let the user correct values and save a dated assessment snapshot.
6. Let the user record payment and attach evidence locally.

A payment record is a user declaration, not proof of distribution or religious acceptance. Later edits must not overwrite the saved snapshot or silently erase an existing obligation.

### F. Track savings gold and Ar-Rahnu

1. Add an existing bar or record a purchase from a tracked account. Review its weight, fine-gold content, THB value and inclusion choice.
2. Select the bars being pledged. Record financing received and the repayment terms without removing the gold from the ledger.
3. Record repayments, release of collateral or a confirmed sale. Review the remaining gold, cash, debt and any unresolved Zakat questions separately.

## 5. Functional Requirements

### FR-01 — Accounts, holdings, and user-selected assessment scope

Supported asset types are cash, bank, fiat e-wallet, investment and physical gold bars (FR-12). Investment subtypes may include stock, ETF, mutual fund, and retirement fund; a subtype is descriptive and does not determine religious treatment.

Each account or holding records a user-defined name, type, currency, owned share, dated opening value (owned weight for gold pending valuation), and source. The canonical ledger amount is always the user’s owned portion, including opening values, transactions, transfers, and valuation snapshots. For joint accounts, optionally retain the whole-account value and a dated ownership percentage (0–100%) as derivation evidence; convert to the owned amount once at entry and clearly label the resulting value. Never multiply an already-owned amount by that percentage again. A percentage change requires an explicit dated owned-balance adjustment; it must not retroactively rescale past entries. Account numbers, broker credentials, tickers, and independently verified product identities are unnecessary.

For each owned balance, require an explicit choice:

| Selection | Contribution to the planning base |
|---|---|
| Full balance | The user’s recorded owned balance |
| Specified amount | A dated amount the user supplies as the portion to include |
| Excluded by user | Zero, with the excluded account still visible in scope details |
| Undecided | Unresolved; never silently treated as zero or fully eligible |

A specified amount must be nonnegative and must not exceed the recorded owned balance. Explain that it is an amount, not a percentage or a ruling. Reconfirm it after a transaction or valuation changes the owned balance; until then mark the selected contribution stale and affected comparisons incomplete. Do not silently scale, clamp, or carry it forward as verified. Record an optional rationale or external advice reference locally.

Changes to ownership, selection, or specified amounts require an effective date. Do not rewrite all prior periods using today’s choices. If historical coverage is missing, mark affected comparisons incomplete. A current selection does not establish prior eligibility.

Show total recorded wealth separately from the selected Zakat base. An investment’s opening value is its value on the opening date, not automatically its historical purchase cost. For investment accounts, units and transaction-level lots are optional in v1; users may track a holding or a combined investment account, without double-counting both.

The first release is THB only; foreign-currency accounts are a later addition and would use dated rates under FR-06. No short positions, margin borrowing, or negative asset balances are modelled in v1; discrepancies require correction or review, not a silent zero clamp.

Restricted access or disputed ownership may be noted and flagged for review. Saving the ledger remains possible. The app must not infer eligibility from future withdrawal access or block entry until it can verify an investment.

### FR-02 — Transactions

Support:

- Income.
- Actual expenses.
- Transfers between owned holdings, including gold purchases and sales, plus separate financing and repayment entries (FR-12).
- Refunds and reversals.
- Explicit reconciliation adjustments and investment valuation adjustments, distinguished from cash flow.
- Manually recorded zakat payments.

Transactions record amount, currency, effective date, account, source, and confirmation status. Optional user-editable categories and notes support everyday bookkeeping. The ledger offers chronological history and filters by date, account, type, and category, plus period income/expense totals excluding transfers and valuation adjustments.

Quick entry defaults to today and a recently used account while keeping both visible and editable. Recurring salary or DCA templates prefill drafts or reminders; a schedule never posts a transaction as fact without confirmation. Users can edit or delete mistakes with an audit trail and recomputation of affected balances and estimates.

Transfers must not become income or expenses in aggregate. Transfer fees are separate expenses. A cash withdrawal into a tracked cash holding is a transfer. DCA purchases and sales between tracked cash and investment holdings use linked movements, not two unrelated receipts or expenses. Where sale proceeds differ from the recorded value removed, record the value difference separately as an investment adjustment. For a full sale, reconcile the holding to its gross sale value, transfer that value to cash, and record fees separately; the closed holding must not retain a fictitious residual balance.

Each transfer links its source and destination; cross-currency transfers retain both amounts and the effective exchange rate. Editing or deleting it updates both sides atomically. Funds sent to or received from an untracked owned account must be flagged as an incomplete transfer, not automatically classified as consumption or earnings.

A 5,000 THB DCA transfer decreases the source by 5,000 and increases the destination by 5,000 before fees. Aggregate recorded wealth is unchanged by that principal movement. If inclusion differs between accounts, the selected base may change; explain this separately and apply only the approved policy to any hawl consequence. A transfer never receives a new-income label or an automatic hawl restart merely because the account changed.

Planned expenses do not reduce current holdings. Expenses already reflected in a reconciled balance must not be deducted twice.

### FR-03 — Balance reconciliation

Users can compare calculated balances with their actual balances.

A discrepancy must offer transaction correction or an explicit adjustment. An adjustment establishes a balance at a point in time; it does not prove that the balance stayed above nisab before that point.

Manual entries, imports, and adjustments must remain distinguishable.

An investment valuation entry supplies the new total owned value and effective date. Compute the adjustment against the existing ledger value after posted transfers, so the new value replaces the previous balance rather than being added to it. Market-value changes are not cash income or expenses. Do not fabricate daily prices or continuous values between snapshots.

Show last-updated dates and prompt for a fresh valuation at the anniversary. A historical snapshot alone cannot prove continuous nisab status. Missing current values or selected amounts must not be filled with zero.

### FR-04 — Nisab and hawl tracking

The app must show:

- Total recorded owned wealth and the user-selected Zakat base, shown separately.
- Applicable nisab and valuation date.
- Known or estimated start date in Hijri and Gregorian forms.
- Projected anniversary.
- Missing evidence and outstanding review items.
- An explanation of the current status.

Use separate indicators for:

| Dimension | Values |
|---|---|
| Tracking status | Start unknown, below nisab, tracking hawl, interrupted, anniversary reached |
| Evidence quality | Supported by records, user-attested, estimated, incomplete |
| Assessment result | Not due under the selected policy, due, needs review |

All comparisons and results must identify their selected scope. Label a numerical result **“Based on the assets and amounts you selected.”** Excluded accounts, undecided accounts, and stale values must be visible from the result.

Compare the selected base with the dated applicable nisab, not a permanently frozen threshold from the first crossing. Reassess relevant history after confirmed transactions, dated valuations, scope corrections, and benchmark updates. A gold-price-only crossing or interruption must use the approved policy; do not invent a daily-reset rule.

Reaching an anniversary alone does not establish an amount due. Display **“Anniversary reached—review values”** while the anniversary review is outstanding. A result labelled due or not due is conditional on the approved policy and supplied scope; incomplete inputs or unsupported cases produce needs review, not a definitive answer.

Under the approved continuity rule, a supported below-nisab event in the selected base interrupts the current hawl. Reaching nisab again starts a new period rather than resuming the previous one.

Automation (2026-11-17): the app recomputes hawl status after every posted record, balance edit, and daily gold-price update, with no user action. The nisab is 85 g of gold at the downloaded price for that date. For an unresolved gold event, retain the last supported history and show needs review (§3). When a supported comparison under the approved rule shows the selected base has fallen below nisab, the hawl resets and the user gets a notice with the date and the record that caused it. When a supported comparison confirms the base reaches nisab again, a new hawl starts automatically. The home card always shows the current state.

Users may accept a suggested start date, enter a known date, or correct it with a reason. Keep system-inferred dates separate from user assertions and show conflicts for review. Do not erase an interruption just because the user changes the displayed start date.

Historical corrections must recompute affected assessments, retain revision history, and explain changes. Existing payment records must be preserved. The treatment of additional receipts must follow the approved policy rather than assigning every receipt the oldest balance’s anniversary.

### FR-04A — Anniversary valuation and Zakat estimate

The review screen itemizes each recorded owned balance and selected contribution, with its effective date, source, currency conversion, and unresolved items. Require confirmation of the anniversary-date values; today’s balance must not silently stand in for a past anniversary.

Calculate and display:

> Estimated Zakat = selected assessment base after any policy-approved adjustments × approved rate.

The proposed lunar-year baseline is 2.5%, subject to the policy gate. Do not automatically deduct debts, apply a profit-only investment method, or assume full portfolio value is required. Investment contributions come from the user’s explicit selection under FR-01. Any adjustment must be itemized, justified by policy, and not applied twice.

Save the complete snapshot, formula, policy version, rates, original dates, evidence status, and outstanding review items. If evidence is incomplete, an illustrative arithmetic estimate may be shown with a needs-review label; it must not be called an amount definitively due. Where a required amount is unknown, show a labelled subtotal or no estimate, not a fabricated complete result.

### FR-05 — Calendar behavior

- Use the approved Hijri convention for hawl anniversaries.
- Display Gregorian equivalents for everyday usability.
- Preserve the date convention used by each assessment.
- Do not implement a hawl by adding one Gregorian year or a universal fixed number of days.
- Handle travel and timezone changes without silently rewriting historical dates.
- Require review of ambiguous imported dates, including Buddhist Era and Gregorian year formats.
- Persist the effective local date, its timezone/calendar convention, and whether the time is known. Store a confirmed timestamp when supplied; never invent a time for date-only entries.
- Use stable identifiers for deterministic display of same-date records, not as evidence of their real chronological order. Transfers are atomic events. A dated valuation must identify which same-day movements it includes; otherwise reconciliation needs review.
- **Hijri date source (owner decision 2026-11-18).** In Thailand the month start follows moon sighting announced by สำนักจุฬาราชมนตรี and can differ by one or two days from calculated calendars. The app:
  1. Downloads Hijri dates from a public global API when online. First candidate: Aladhan (`api.aladhan.com/v1/gToH` and its Hijri calendar endpoints), which needs no key and offers several calendar methods. Before release, confirm its terms, rate limits, and which method best matches past Thai announcements; choose the method from that comparison. The request sends only dates, never financial data.
  2. Stores downloaded dates locally and works offline. Without downloaded data it falls back to the built-in tabular calendar, labelled “calculated”.
  3. Lets the user shift the calendar by −2, −1, 0, +1, or +2 days.
  4. Records with every hawl date its source (downloaded, calculated, or user-shifted) and the shift in force. Changing the shift or receiving corrected dates recomputes the anniversary and notifies the user of the new date; saved assessments keep the date convention they used.
- **Hijri date setting UI.** One screen, plain words, no jargon such as “tabular” or “method”: “Today in the Islamic calendar: 8 Jumada al-Akhirah 1448”, a short line “Does this match the date announced by สำนักจุฬาราชมนตรี or your mosque?”, and the buttons **One day earlier** / **Matches** / **One day later** (up to two days either way). Show the effect immediately, for example “Your Zakat due date becomes 3 Ramadan 1448 (Sat 13 Feb 2027).” The same prompt appears once during onboarding and can be reached from Zakat settings.
- Backdated edits recompute the affected period. If unknown same-day ordering could create or remove a nisab crossing/interruption, keep evidence incomplete and request chronology clarification rather than infer continuity from an arbitrary ordering. Approved fixtures must cover date-only records and events around the Hijri date boundary.

### FR-06 — Public valuation data

Public price, FX, and policy data may be downloaded without uploading holdings or transactions.

Each assessment retains the data needed to reproduce its valuation: source, effective date, currency, benchmark, rates, and policy version.

When data is stale or missing:

- Recordkeeping remains available.
- Cached comparisons display their age.
- Definitive assessments requiring unavailable data remain incomplete.
- No zero-value fallback is permitted.

The gold price provider is the Gold Traders Association of Thailand (สมาคมค้าทองคำ, goldtraders.or.th): its announced 96.5% gold bar price per baht-weight (owner decision 2026-12-19). Its terms of use for the price data, historical coverage, freshness limits, and whether the buying or the selling price is the nisab reference must be resolved before production approval. In Thailand the gold quote’s unit and purity must match the reviewed nisab convention; the user’s illustrative 5.66 × quoted-price formula is not an approved implementation rule.

The app downloads the Thai gold price automatically (at least daily when online) and keeps each dated price locally for nisab history and bar valuations. Users do not enter gold prices; a manual price remains possible only as an offline fallback and is labelled user-supplied. The download sends no holdings or transactions.

For bars, [Thailand’s Gold Traders Association](https://www.goldtraders.or.th/definition-of-gold-bars-and-gold-jewelry) specifies 15.244 g per baht-weight. Store the entered unit and purity. Calculate fine grams as owned gross grams × purity fraction. One baht-weight at 96.5% contains 14.71046 g fine gold. Under the proposed 85 g fine standard, compare unrounded quantities against 85 g. The equivalent 85 ÷ 14.71046 ≈ 5.7782 baht-weight is for display only.

Value a matching 96.5% bar by multiplying its owned baht-weight by the applicable dated THB quote. For the proposed benchmark, multiply 85 g by the price per fine gram derived from the reference quote. Apply purity exactly once. Record each quote’s purpose, side, date, source, unit and purity. A different purity needs a matching quote or an approved conversion. Missing or incompatible data leaves the affected value unresolved. A price change alone cannot alter physical weight or trigger a gold-only fine-weight crossing.

Investment quotes are not required public-data feeds in v1. Users supply dated investment values locally. Optional manually supplied benchmark/FX data must record its source and remain user-supplied; it cannot bypass validation or freshness rules.

### FR-07 — On-device slip capture

The first Android milestone targets image e-slips that bank apps save to the phone gallery, from Thai banks and fiat e-wallets including KBank, SCB, Krungthai, Bangkok Bank, ttb, GSB, TrueMoney, and PaoTung. These are target providers, not a claim of tested support. The existing on-device PaddleOCR spike and generic Thai-label template are starting points; real sample evaluation determines supported layouts. PDFs, shop-receipt OCR, cloud OCR, and bank-private storage access are outside this milestone.

Required scan flow:

1. Discover newly accessible candidate images when the unlocked app opens or returns to the foreground. Filename/folder rules are hints, not proof of origin or complete coverage.
2. Default (**Read slips automatically** setting on): if new candidates exist, start local OCR immediately and show a small “Reading N new slips” status; the user can keep using the app. With the setting off, ask “New slips found. Scan now?” with **Scan now / Not now**. With no new candidates, show nothing. Always provide **Scan now**.
3. Run local OCR only while the unlocked app is open. The first bulk scan covers all matching accessible images, newest first, with progress, pause/resume, and continued app use. Before accepting completeness, freeze a versioned candidate-rule manifest and a fixture library with explicit included/excluded image IDs and expected order; do not claim every slip on the phone can be found. Later scans process new/changed candidates idempotently.
4. Auto-import entries whose amount, currency, date, owned account, direction, and duplicate/transfer checks pass the validated import policy. Automatically posted entries update balances and appear in the normal transaction list without per-slip confirmation.
5. Automatically categorize when rules can do so; use **Unknown** when only the category is uncertain. Category uncertainty alone does not block otherwise valid posting.
6. Show uncertain amounts/dates/accounts/directions, suspected duplicates, and ambiguous own-account transfers as pending entries without balance effects. Users resolve them through the normal editor. Batch confirmation may assist pending review, but universal inbox review is no longer required.
7. Retain the source slip locally, import provenance, validation/template version, and a correction/undo path. Automatic validation does not mean human confirmation or verified OCR accuracy; maintain this distinction in history and downstream planning evidence.

Permission and integrity requirements:

- Request only access needed for images. Honor denial, partial photo access, selected-folder grants, and revoked access; keep manual image/gallery/camera import available. Android image shares remain a desired input route subject to platform implementation.
- Broad image discovery is conditional on Android permissions and distribution-policy eligibility. Provide selected-folder/import fallback; do not depend on MANAGE_EXTERNAL_STORAGE or promise access to every phone folder.
- Do not run OCR in the background while the app is closed. Reading on app open is the default and is explained during onboarding; the user can turn it off. Image access remains a separate OS permission.
- Never invent unreadable fields, infer direction from amount alone, or infer ownership from a filename. Unknown account/transfer mappings require user resolution.
- Detect exact reimports and probable duplicates, including across rescans, restarts, backups, edits, and anonymous-to-verified identity upgrades. A posted result and its source link must survive interruption exactly once.
- Historical slip import must not double-count opening/reconciled balances, earlier manual transactions, paired transfer slips, or payment records. Unresolved coverage stays pending.
- Corrections retain history and recompute affected balances; voiding a duplicate must not delete the original photo from the user's gallery. A slip never proves complete account history or actual available balance.
- Supported provider/layout claims require a held-out, consented or appropriately synthetic test corpus and measured extraction/import outcomes. Existing synthetic OCR tests do not establish real-slip accuracy. No remote OCR fallback is permitted.

### FR-08 — Guidance and notifications

Provide reviewed explanations of:

- Nisab versus hawl.
- Recorded wealth versus the selected assessment base, user exclusions, undecided accounts, and supported asset types.
- Actual spending versus earmarked money.
- Transfers, DCA, fees, duplicate counting, and investment value changes versus income.
- Gold weight versus THB value, ownership during a pledge, and how financing differs from sale proceeds.
- Unknown start dates.
- Interrupted hawl.
- Ramadan versus the user’s own anniversary.

Use local notifications for pending reviews, hawl resets, and Zakat due dates. Schedule reminders 30 days and 7 days before the anniversary and on the day. When the assessment needs review, prompt the user to review it without declaring payment due. Show an amount due in the app only when supported by FR-04A. Notifications must avoid exposing amounts on the lock screen by default.

Notification denial must not block use. The dashboard must retain the relevant tasks and dates. Let users change or disable reminder preferences; revise scheduled reminders when relevant dates change.

### FR-09 — Reports and payment history

PDF and CSV exports must identify:

- Assessment scope and the statement that inputs are user-selected.
- Included contributions, recorded balances, user exclusions, undecided items, and valuation timestamps.
- Nisab and valuation evidence, including bar weight, purity, dated quote, pledge status and any unresolved payment access issue.
- Hawl dates and evidence quality.
- Rule version.
- Result and limitations.
- Manually recorded payments.

Exports require an explicit user action and a warning that ordinary PDF/CSV files are not encrypted backups.

Payment records include amount, currency, effective date, linked assessment, and optional local receipt. Any outstanding-balance display must use the approved payment-conversion and allocation rules and must not double-count a payment also recorded as spending.

### FR-10 — Backup, restoration, and deletion

The first release provides password-protected encrypted backup files containing the ledger, gold and pledge history, linked financing and settlements, dated valuations, inclusion and ownership history, manual date corrections, templates, settings, assessment history, and retained attachments.

Requirements:

- Authenticated encryption with established cryptographic libraries.
- A backup password independent of device biometrics.
- Clear notice that the service cannot recover a forgotten backup password.
- Integrity and compatibility validation before restoration.
- No partial overwrite after a failed restore.
- First-release restoration replaces the local dataset after confirmation; it does not merge datasets.
- Complete in-app deletion of financial records and app-managed temporary files.
- Clear distinction between deleting app data and deleting exported files or original photos.

Exclude sensitive app-managed data from automatic OS cloud backups. User-selected exports may be stored in a cloud destination at the user’s discretion.

### FR-11 — Spending tools, habits, and credit cards

- **Categories and tags:** default categories with icons; users create, rename, reorder, and delete categories and tags. Auto-categorize uses a local list of known merchants and the user’s previous choices; it never sends merchant data off the device.
- **Budgets:** monthly budgets per category or tag, with progress on the home screen and a local alert when spending passes a set share (for example 80%) and 100%. Budgets do not affect balances or Zakat.
- **Reports:** spending by category, month-over-month chart, quarterly and yearly summaries, search, sort by amount, and filters by bank, card, category, and tag. A user-chosen month start day applies to spending reports only, never to hawl.
- **Streak and widget:** a daily recording streak (a day counts when the user records or reviews records) and a home-screen widget for quick entry and the streak. The widget hides amounts by default.
- **Credit cards:** cards are debt accounts. Card spending is recorded against the card; paying the bill is a transfer from a bank account. Statement import (PDF or image, on-device) lets the user choose which items to record and skips items already recorded. Card balances appear under debts, separately from total money, and are not deducted from the Zakat base (§3).
- **Export:** CSV export of records follows FR-09 rules.

### FR-12 — Physical gold bars and Ar-Rahnu

- **Holding.** Record a name, owned weight in grams or Thai baht-weight (บาททองคำ), purity, acquisition date or unknown, source and dated changes. Keep acquisition history for bars bought at different times. Apply FR-01 inclusion choices to each holding. Allow incomplete opening records and show missing facts. Keep valued gold in recorded wealth, separate from spendable money. Show known subtotals if valuation is incomplete.
- **Purchase and sale.** Link the weight added or removed to the actual THB paid or received under FR-02. Record valuation differences separately from cash flow. Record fees as expenses. Keep the funding history for hawl review. Repricing changes the THB value without creating income or spending.
- **Pledge.** Mark only the affected bars or weight as pledged. Record the pledge date, financing principal, outstanding amount, maturity if known and any actual release date. Prevent overlapping pledges of the same weight. The owner retains the original holding and acquisition history. The pledge does not create another gold asset or a sale. Recording an existing pledge must not credit historical proceeds to an opening balance a second time.
- **Financing.** Link new proceeds to the receiving account and the liability. Principal received is borrowing. Principal repaid reduces cash and debt together. Exclude both from income and spending, record fees separately and reconcile imported slips against existing entries. Show debt separately with no automatic deduction. Assess cash still held only through its account and the approved receipt rule.
- **Redemption and enforcement.** Release the confirmed weight on redemption without recording another purchase. An overdue date alone cannot establish loss of ownership. On confirmed sale or auction, remove only the weight sold on the effective date, reconcile gross proceeds against fees, debt settled, any remaining debt and cash returned. Credit only the actual surplus to cash. Preserve previous assessments. Uncertain ownership or settlement requires review.
- **Review.** Keep weight, ownership and payment access separate. Preserve hawl evidence through custody changes. Apply §3 to each affected assessment and explain any uncertainty. Corrections and reversals update all linked records atomically.

## 6. Privacy and Architecture Boundaries

All financial interpretation, OCR, balances, rules execution, and report generation run on-device.

The first release must not send:

- Slip images or extracted text.
- Balances or transactions.
- Bank, wallet, or investment account identifiers.
- Gold holdings, weights, pledge details, financing or settlement records.
- Hawl dates or assessment results.

Supabase is limited to anonymous/verified identity and email and authentication/session metadata. Scan allowances and paid entitlements are deferred with monetization. The gold-price download is a public-data request (FR-06); this decision does not add a Supabase reference-data catalog. This exception does not authorize uploading financial ledgers, bank-slip images/text, local account names/IDs, balances, hawl dates, or assessments. Anonymous identity is not permission for behavior analytics. Signing in must not upload, merge, delete, or restore local financial datasets. Public-data services must not require a financial profile. Disclose identity, store and ordinary network metadata separately from the on-device financial-data promise.

Use encrypted local storage with keys protected by platform facilities. Do not include financial content in logs, crash reports, notifications, or analytics.

Original photos may already exist in the user’s photo-cloud service. The privacy statement must distinguish this from uploads performed by JaiZakat.

### Minimum internal interfaces

Keep separate components for:

- Ledger, account ownership and inclusion history, and reconciliation.
- Slip extraction and review.
- Valuation snapshots.
- Versioned calculation policy.
- Assessment and explanation generation.
- Calendar conversion.
- Backup and restoration.
- Local notifications.

The calculation interface accepts posted financial history with explicit source, confirmation and evidence status, ownership and inclusion history, user-declared investment amounts, bar weights and purities, pledge events, dated valuation snapshots, start-date assertions with evidence status, and a policy version. It returns a result, evidence limitations, explanation, and relevant dates.

Use decimal-safe financial arithmetic and explicit currency precision. Persist posted changes atomically, and make import retries idempotent. Preserve the distinction between pending extracted entries, automatically posted entries and explicitly user-confirmed ledger entries.

No financial-record server API is required.

The existing web/backend implementation is not the target architecture. Any reused code must pass mobile privacy and calculation checks. Existing implementation specifications must be reconciled with this PRD before being used as release instructions.

## 7. Production Quality Requirements

The following are launch targets, not claims about current capability:

| Area | Acceptance target |
|---|---|
| Calculation correctness | All approved reference cases pass; no unresolved critical calculation defects |
| Manual-entry usability | Proposed beta target: at least 80% of participants record a routine expense unaided within 15 seconds after onboarding |
| Scope comprehension | Proposed beta target: at least 80% distinguish total wealth from the selected base and understand that the app has not verified asset eligibility |
| Data durability | No loss or duplication of confirmed entries during tested crashes, retries, upgrades, or restores |
| Local performance | Dashboard usable within 2 seconds on agreed reference devices with 10,000 transactions |
| Recalculation | Complete within 3 seconds for the reference dataset, or show responsive progress |
| Slip extraction | At least 95% exact amount/date extraction on clear, supported-template test slips; auto-post eligibility has a separately measured validation policy, while ambiguous entries remain pending |
| OCR latency | 95th percentile within 5 seconds per reference image on agreed devices |
| Stability | At least 99.5% crash-free sessions in consented beta measurement |
| Accessibility | Core journeys usable with VoiceOver, TalkBack, enlarged text, and without color-only indicators |
| Privacy | Network inspection confirms no financial payload leaves the device |

Reference devices, OS support, and the slip test corpus must be fixed before performance acceptance begins. Report OCR results by supported bank/template as well as overall, using a held-out corpus. Financial payloads must remain excluded from any consented diagnostic measurement.

## 8. Verification and Release Gates

Testing must include:

- Below, exactly at, and above nisab, including fine-weight boundaries, combined cash and gold, different purities and missing historical quotes.
- Gold purchases from qualifying and mixed funds, partial pledges, redemption, duplicate slips, auction settlement, restricted access, backdated corrections and encrypted restoration of all linked records.
- First known crossing and uncertain historical crossings.
- Spending that does and does not interrupt hawl.
- New salary receipts under the approved policy.
- Existing due obligations followed by later spending.
- Same-account corrections, linked transfer edits/deletions, fees, refunds, and duplicates.
- DCA transfers, sale proceeds returning to tracked cash, cross-currency transfers, and untracked owned destinations.
- Full, specified, excluded, and undecided inclusion choices, dated changes, and owned-share application exactly once.
- Valuation adjustments that replace values without becoming income or double-counting transfers.
- Missing valuation history, stale specified amounts, and user start-date corrections that conflict with recorded history.
- Anniversary value confirmation, partial estimates, saved-snapshot revisions, and payment allocation.
- Missing history and reconciliation adjustments.
- Foreign currencies and unavailable historical rates.
- Benchmark changes under the approved valuation rule.
- Hijri year boundaries, ambiguous imported dates, known-time and date-only entries, same-day valuation/transfer ordering, and backdated corrections.
- Incorrect OCR, unsupported slips, duplicate images, and revoked permissions.
- Auto-post eligibility, Unknown category, pending balance exclusion, opening-balance overlap, transfer ambiguity, crash/rescan idempotency, source retention and undo.
- Anonymous offline use, email-code upgrade without duplicate identities/data, and app-lock fallback.
- Automatic slip reading on app open, the ask-first setting, automatic hawl reset and restart, gold-price download failure and offline fallback, Zakat-due reminders, budgets, streak, widget privacy, and credit-card statement duplicates.
- Offline operation and reconnection.
- App termination during writes and backup operations.
- Wrong-password, corrupted, incompatible, and interrupted restores.
- Database upgrades and assessment reproducibility.
- Data deletion and network privacy.
- Thai/English content and accessibility.

Production release requires:

1. Approval of the exact calculation policy and fixtures under §3: an owner-recorded al-Majmūʿ citation for every ruling.
2. A published supported-slip matrix backed by test evidence.
3. Security review of storage, exports, restoration, and network behavior.
4. Successful end-to-end testing on both platforms.
5. Reviewed privacy disclosures and platform permission compliance.
6. No unresolved critical or high-severity defects.
7. A staged rollout, support process, and procedure for calculation defects.

A defective policy must be replaceable without deleting user history. Updated or withdrawn assessments must remain explainable. Support must not require users to upload their financial records; any diagnostic sharing must be explicit and scrubbed of financial content.

## 9. Validation, Success Measures, and Delivery

### User validation

Recruit Thai Muslims using notebooks, spreadsheets, and money-tracking apps, including salaried savers with monthly DCA and retirement investments. Test whether they can:

- Establish a start date or correctly identify why it remains uncertain.
- Explain their hawl status.
- Record expenses quickly, use templates, and distinguish DCA transfers from expenses and investment value changes.
- Understand auto-imported versus pending entries, correct OCR errors, and distinguish Unknown category from unknown amount/account.
- Reconcile balances, choose the assessment scope, and distinguish total wealth from the selected base.
- Explain where their data is stored.
- Restore their own encrypted backup.

Test the complete anniversary review without waiting a year by using clearly labelled simulated histories. Track repeat use over a four-week pilot and weekly maintenance time, including whether missing entries or forgotten valuations make the timeline unhelpful. Proposed pilot target: at least 60% of enrolled participants reconcile balances in three of four weeks; validate this target during recruitment. These are decision thresholds, not current evidence of demand.

Measure task success, time spent, correction rates, and recurring confusion through consented research. Do not upload financial records to measure adoption.

### Delivery sequence

1. **Usability and ledger prototype:** validate fast entry, account management, templates, DCA transfers, inclusion choices, and reconciliation. Use labelled sample calculations; ordinary recordkeeping need not wait for religious-policy approval.
2. **Policy and calculation feasibility:** approve supported rule behavior and user-declared investment handling; define calendar, nisab/FX data, and uncertain-history behavior. Prototype calculations remain provisional until approved.
3. **Zakat planning:** implement dated scope history, threshold comparisons, Hijri timeline, manual corrections, anniversary review, and saved estimates against approved fixtures.
4. **Android daily-use milestone:** rebuild the home, entry, and navigation around §2A; validate automatic image-slip reading with pending review, automatic hawl with downloaded gold price, budgets, reports, streak, widget, credit-card import, default app lock, optional anonymous/email-code identity, and encrypted backup/restore. Repeat the validated journeys on iOS afterward; this milestone does not reduce the complete production scope.
5. **Production validation and staged launch:** complete security, accessibility, localization, reliability, policy, and habit-validation gates before wider release.

Business support follows a separate requirements phase after personal workflows have evidence of usefulness. No business calculations or shared/company profiles are committed in the first release.

### Assumptions and future boundary

- One individual and one local financial profile per installation. An identity or subscription is not a cloud copy of that profile.
- Thailand-first product with Thai and English.
- iOS and Android have equivalent core capabilities; photo discovery may differ.
- Every feature is free for now, including automatic slip reading and bulk scanning; no advertising. Monetization is a later decision and must keep core tracking, slip reading, hawl tracking, and backup/restore free.
- Android is the first validation platform; iOS follows. Both remain in production scope.
- Encrypted export is included for every user.
- Cloud backup is a later, opt-in product requiring a separate recovery and encryption specification.
- Religious policy approval and OCR feasibility are release dependencies; production readiness is established through the acceptance evidence above.

### Decisions required before implementation acceptance

| Decision | Required evidence or outcome |
|---|---|
| Religious calculation policy | Owner-recorded al-Majmūʿ citation for every ruling, approved version, references, and worked fixtures, including declared investment amounts, ownership/inclusion changes, uncertain chronology, and gold-price-only threshold changes |
| Gold bars and Ar-Rahnu | Approve the §3 applications, including the exchange rule, financing receipts and payment access. Verify FR-06 conversions and FR-12 ownership, debt and settlement examples. |
| User-managed scope | Clear full/specified/excluded/undecided behavior; no asset-verification requirement; usability evidence that users understand the result’s scope |
| Calendar convention | Downloaded Hijri dates with user shift (FR-05, 2026-11-18); still needed: chosen API method compared against past สำนักจุฬาราชมนตรี announcements, API terms and limits, al-Majmūʿ citation for the date rules, and historical date-boundary behavior |
| Valuation providers | Licensed feeds with verified historical coverage and defined freshness limits |
| Mobile implementation stack and OS range | Demonstrated local encryption, OCR, photo access, backup/restore, and accessibility on both platforms |
| Supported bank-slip templates | Representative held-out corpus and measured extraction results |
| Reference devices and beta measurement | Agreed performance baseline and consented diagnostics without financial payloads |

These decisions must be resolved with evidence during policy and feasibility work. They are not permission to substitute unreviewed religious rules, remote OCR, or cloud financial storage.

## 10. Worked Product Acceptance Scenarios

These examples verify bookkeeping and explanations. They do not establish a religious ruling, a live gold price, or an approved Thai nisab conversion.

| Scenario | Required outcome |
|---|---|
| User records cash 40,000 THB, funds 120,000 THB, and stocks 9,000 THB | Total recorded wealth is 169,000 THB. Selected base is shown only according to explicit inclusion choices; optional names/tickers need no verification. |
| User receives a 300,000 THB bonus into tracked cash | Cash becomes 340,000 THB and total wealth becomes 469,000 THB. If all balances are explicitly included, the selected base is 469,000 THB. Receipt/hawl treatment still follows the approved policy. |
| Test fixture supplies a nisab of 375,824 THB | All-included selected base crosses the fixture threshold after the bonus. Suggest a supported start date or a provisional date based on the available history. If investments are undecided, show the known cash subtotal of 340,000 THB and an incomplete comparison; do not infer a full base. |
| User transfers 5,000 THB from cash to an investment account | Cash decreases by 5,000; investment increases by 5,000. With identical inclusion and no fees, both aggregate wealth and selected base remain unchanged. No duplicate income and no transfer-triggered hawl restart. |
| User updates that investment from 125,000 to 128,000 THB | Record a dated +3,000 valuation adjustment; do not add 128,000 to the existing value or show 3,000 as cash income. Reconfirm a specified inclusion amount if one exists. |
| Nisab changes while recorded balances remain unchanged | Use the dated benchmark and reviewed transition rule, and explain the cause. Stale investment values or missing intervals cannot prove continuity. |
| User changes a start date or inclusion choice | Capture the effective date, source/reason, and prior version. Recompute only affected history, preserve saved assessments/payments, and expose conflicts rather than silently declaring continuity. |
| Anniversary arrives with confirmed selected base 500,000 THB and an approved 2.5% fixture | Display arithmetic of 500,000 × 2.5% = 12,500 THB. Present liability status separately; unresolved hawl evidence keeps the result needs review. |
| User cannot supply an investment value at the anniversary | Keep the ledger usable, show missing inputs and a labelled known subtotal, and do not publish a definitive full amount due. |
| Joint account value is 100,000 THB and owned share is 50% | Store owned balance 50,000 THB, with optional whole-value/share evidence. Transferring 5,000 THB of that owned money to a personal account leaves 45,000 there and adds 5,000 at the destination. A later confirmed owned valuation of 48,000 records +3,000; do not halve it again. |
| Two date-only transactions could put the selected base below nisab depending on their order | Display records deterministically but mark continuity incomplete until the relevant chronology is clarified. Saving entries remains available. |
| User excludes an account without selling it or changing ownership | Preserve the ledger and show the changed selected scope. Apply the reviewed inclusion-change rule or show needs review; a preference toggle alone does not cancel an existing obligation. |
| Two 96.5% bar fixtures weigh 5.77 and 5.78 baht-weight respectively | Test each separately. Fine weights are 84.8793542 g and 85.0264588 g. Under the proposed 85 g standard only the second reaches the gold-only threshold. Neither proves a completed hawl. |
| Each of cash and bars is below nisab. The fixture values cash at 200,000 THB and 3 baht-weight of 96.5% bars at 60,000 THB each. | At the same quote the proposed 85 g benchmark is about 346,692 THB. The combined 380,000 THB clears it. Show this only as an illustrative comparison pending aggregation approval and hawl evidence. |
| Cash already above nisab is partly exchanged for bars one month before its anniversary | Link the purchase, retain the cash history and acquisition date, and show needs review until the exchange rule is approved. No automatic restart or assumed continuity. |
| Fixture quote is 60,000 THB per baht-weight of 96.5% gold. Of 10 baht-weight owned, 5 are pledged. Bank balance of 200,000 THB already includes financing proceeds. Debt outstanding is 200,000 THB. | Gold is 600,000 THB once. With full selection, an illustrative combined base is 800,000 THB and 2.5% is 20,000 THB if all conditions hold. Show debt separately. Do not credit proceeds again or infer payment ability. |
| User repays 200,000 THB from that bank and redeems the bars without fees | Bank and debt both reach zero. All 10 baht-weight remain owned and are now unpledged. Preserve acquisition dates and any earlier outstanding assessment. |
| Instead, the pledged 5 baht-weight are auctioned for 300,000 THB with 2,000 THB fees and 200,000 THB settlement | Retain 5 baht-weight, clear the debt and credit 98,000 THB once. A maturity notice alone makes none of these changes. |
| All bars are pledged at the anniversary and the owner cannot access them or other funds | Keep the anniversary and any established obligation visible. Flag payment timing for review without assuming redemption is the due date. |
